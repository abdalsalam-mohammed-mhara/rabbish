<?php

namespace App\Http\Controllers;

use App\Models\Category;
use App\Models\Make;
use App\Models\Part;
use App\Models\Store;
use App\Models\VehicleModel;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** Public, unauthenticated browsing — only active parts of active stores. */
class CatalogController extends Controller
{
    public function makes()
    {
        return $this->ok(Make::where('is_active', true)->orderBy('name_en')->get());
    }

    public function models(Make $make)
    {
        return $this->ok($make->models()->orderBy('name_en')->get());
    }

    public function engines(VehicleModel $model)
    {
        return $this->ok($model->engines);
    }

    public function categories()
    {
        return $this->ok(Category::whereNull('parent_id')->where('is_active', true)->with('children')->orderBy('sort')->get());
    }

    public function parts(Request $request)
    {
        // Mobile clients send `condition=good,excellent`; web clients may send condition[]=…
        if (is_string($request->query('condition'))) {
            $request->merge(['condition' => array_filter(explode(',', $request->query('condition')))]);
        }
        $f = $request->validate([
            'q' => ['nullable', 'string', 'max:100'],
            'oem' => ['nullable', 'string', 'max:60'],
            'category_id' => ['nullable', 'integer'],
            'make_id' => ['nullable', 'integer'],
            'model_id' => ['nullable', 'integer'],
            'year' => ['nullable', 'integer', 'between:1960,2100'],
            'engine_id' => ['nullable', 'integer'],
            'condition' => ['nullable', 'array'],
            'condition.*' => [Rule::in(['like_new', 'excellent', 'good', 'fair', 'needs_inspection'])],
            'min_price' => ['nullable', 'integer', 'min:0'],
            'max_price' => ['nullable', 'integer', 'min:0'],
            'in_stock' => ['nullable', 'boolean'],
            'store_id' => ['nullable', 'integer'],
            'sort' => ['nullable', Rule::in(['newest', 'price_asc', 'price_desc', 'popular'])],
        ]);

        $q = Part::query()
            ->with(['images' => fn ($i) => $i->limit(1), 'store:id,name_ar,name_en,city', 'category:id,name_ar,name_en,icon,parent_id', 'category.parent:id,icon', 'donorVehicle.vehicleModel.make'])
            ->where('parts.status', 'active')
            ->whereHas('store', fn ($s) => $s->selling());

        if (! empty($f['q'])) {
            $term = $f['q'];
            $fulltext = $q->getConnection()->getDriverName() === 'mysql';
            $q->where(fn ($w) => $w->when($fulltext, fn ($x) => $x->orWhereFullText(['title_ar', 'title_en', 'oem_number'], $term))
                ->orWhere('title_ar', 'like', "%{$term}%")->orWhere('title_en', 'like', "%{$term}%")->orWhere('oem_number', 'like', "{$term}%"));
        }
        if (! empty($f['oem'])) {
            $q->where('oem_number', 'like', str_replace([' ', '-'], '', $f['oem']).'%');
        }
        if (! empty($f['category_id'])) {
            $ids = Category::where('parent_id', $f['category_id'])->pluck('id')->push($f['category_id']);
            $q->whereIn('category_id', $ids);
        }
        if (! empty($f['model_id'])) {
            $q->fits($f['model_id'], $f['year'] ?? null, $f['engine_id'] ?? null);
        } elseif (! empty($f['make_id'])) {
            $q->whereHas('compatibilities.vehicleModel', fn ($m) => $m->where('make_id', $f['make_id']));
        }
        if (! empty($f['condition'])) {
            $q->whereIn('condition', $f['condition']);
        }
        if (isset($f['min_price'])) {
            $q->where('price', '>=', $f['min_price']);
        }
        if (isset($f['max_price'])) {
            $q->where('price', '<=', $f['max_price']);
        }
        if ($request->boolean('in_stock', true)) {
            $q->whereColumn('quantity_on_hand', '>', 'quantity_reserved');
        }
        if (! empty($f['store_id'])) {
            $q->where('store_id', $f['store_id']);
        }

        match ($f['sort'] ?? 'newest') {
            'price_asc' => $q->orderBy('price'),
            'price_desc' => $q->orderByDesc('price'),
            'popular' => $q->orderByDesc('views'),
            default => $q->latest(),
        };

        return $this->ok($q->paginate($this->perPage()));
    }

    public function part(int $id)
    {
        $part = Part::with([
            'images', 'category.parent', 'store:id,name_ar,name_en,city,address,lat,lng,phone,cancellation_window_min',
            'compatibilities.vehicleModel.make', 'compatibilities.engine', 'donorVehicle.vehicleModel.make', 'donorVehicle.engine',
        ])->where('status', 'active')->whereHas('store', fn ($s) => $s->selling())->findOrFail($id);

        $part->increment('views');

        $similar = Part::with(['images' => fn ($i) => $i->limit(1), 'store:id,name_ar,name_en'])
            ->sellable()->whereKeyNot($id)
            ->where(fn ($w) => $w->where('oem_number', $part->oem_number)->orWhere('category_id', $part->category_id))
            ->limit(8)->get();

        return $this->ok($part, ['similar' => $similar]);
    }

    /** Active stores; `lat`/`lng` sort by distance. Also used by drivers to name the store they work with. */
    public function stores(Request $request)
    {
        $f = $request->validate([
            'q' => ['nullable', 'string', 'max:100'], 'city' => ['nullable', 'string', 'max:60'],
            'lat' => ['nullable', 'numeric', 'between:-90,90'], 'lng' => ['nullable', 'numeric', 'between:-180,180'],
        ]);
        $q = Store::selling()
            ->select(['id', 'name_ar', 'name_en', 'city', 'address', 'lat', 'lng', 'phone', 'logo_path'])
            ->withCount(['parts' => fn ($p) => $p->where('status', 'active')->whereColumn('quantity_on_hand', '>', 'quantity_reserved')])
            ->when($f['city'] ?? null, fn ($q, $c) => $q->where('city', $c))
            ->when($f['q'] ?? null, fn ($q, $t) => $q->where(fn ($w) => $w->where('name_ar', 'like', "%$t%")->orWhere('name_en', 'like', "%$t%")));

        if (isset($f['lat'], $f['lng'])) {
            // Flat approximation scaled by latitude: exact enough to rank stores inside one country.
            $k = cos(deg2rad((float) $f['lat'])) ** 2;
            $q->orderByRaw('(lat - ?) * (lat - ?) + (lng - ?) * (lng - ?) * ?', [$f['lat'], $f['lat'], $f['lng'], $f['lng'], $k]);
        } else {
            $q->orderByDesc('parts_count');
        }

        return $this->ok($q->paginate($this->perPage()));
    }

    public function store(int $id)
    {
        $store = Store::selling()->select(['id', 'name_ar', 'name_en', 'city', 'address', 'lat', 'lng', 'phone', 'logo_path', 'opening_hours'])->findOrFail($id);

        return $this->ok($store, ['parts_count' => Part::where('store_id', $id)->sellable()->count()]);
    }
}
