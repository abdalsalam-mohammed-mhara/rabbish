<?php

namespace App\Http\Controllers\Store;

use App\Http\Controllers\Controller;
use App\Models\Part;
use App\Services\InventoryService;
use App\Services\SubscriptionService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

class PartController extends Controller
{
    public function __construct(private readonly InventoryService $inventory, private readonly SubscriptionService $subscriptions) {}

    public function index(Request $request)
    {
        $q = Part::with(['images' => fn ($i) => $i->limit(1), 'category:id,name_ar,name_en,icon,parent_id', 'category.parent:id,icon', 'donorVehicle.vehicleModel.make'])
            ->when($request->query('status'), fn ($q, $s) => $q->where('status', $s), fn ($q) => $q->where('status', '!=', 'archived'))
            ->when($request->query('q'), fn ($q, $t) => $q->where(fn ($w) => $w->where('title_ar', 'like', "%$t%")
                ->orWhere('title_en', 'like', "%$t%")->orWhere('oem_number', 'like', "$t%")->orWhere('sku', $t)))
            ->when($request->query('category_id'), fn ($q, $c) => $q->where('category_id', $c))
            ->when($request->boolean('low_stock'), fn ($q) => $q->whereRaw('quantity_on_hand - quantity_reserved <= low_stock_threshold'))
            ->latest();

        return $this->ok($q->paginate($this->perPage()));
    }

    public function show(Part $part)
    {
        return $this->ok($part->load('images', 'category', 'compatibilities.vehicleModel.make', 'compatibilities.engine', 'donorVehicle.vehicleModel.make'));
    }

    public function store(Request $request)
    {
        $this->subscriptions->assertCanAddPart($request->attributes->get('store'));
        $data = $this->validated($request);
        $part = DB::transaction(function () use ($data, $request) {
            $initialQty = $data['quantity'] ?? 1;
            unset($data['quantity']);
            $compat = $data['compatibilities'] ?? [];
            unset($data['compatibilities']);

            $part = $request->attributes->get('store')->parts()->create($data + ['quantity_on_hand' => 0]);
            $part->compatibilities()->createMany($compat);
            $this->inventory->adjust($part, 'intake', $initialQty, $request->user()->id, 'Initial stock');

            return $part;
        });

        return $this->ok($part->fresh(['compatibilities']), status: 201);
    }

    public function update(Request $request, Part $part)
    {
        $data = $this->validated($request, $part);
        unset($data['quantity']); // stock changes go through /stock to keep the ledger honest

        DB::transaction(function () use ($part, $data) {
            if (array_key_exists('compatibilities', $data)) {
                $part->compatibilities()->delete();
                $part->compatibilities()->createMany($data['compatibilities']);
                unset($data['compatibilities']);
            }
            $part->update($data);
        });

        return $this->ok($part->fresh(['compatibilities', 'images']));
    }

    public function archive(Part $part)
    {
        abort_if($part->quantity_reserved > 0, 409, 'Part is reserved by open orders.');
        $part->update(['status' => 'archived']);

        return $this->ok($part);
    }

    public function uploadImages(Request $request, Part $part)
    {
        $request->validate(['images' => ['required', 'array', 'max:10'], 'images.*' => ['image', 'max:8192']]);
        $start = (int) $part->images()->max('sort');
        foreach ($request->file('images') as $i => $file) {
            $path = $file->store("stores/{$part->store_id}/parts/{$part->id}", ['visibility' => 'public']);
            $part->images()->create(['path' => $path, 'sort' => $start + $i + 1]);
        }

        return $this->ok($part->images()->get(), status: 201);
    }

    public function deleteImage(Part $part, int $image)
    {
        $img = $part->images()->findOrFail($image);
        if (! str_starts_with($img->path, 'http')) {
            Storage::delete($img->path);
        }
        $img->delete();

        return $this->ok($part->images()->get());
    }

    public function adjustStock(Request $request, Part $part)
    {
        $data = $request->validate([
            'type' => ['required', Rule::in(['intake', 'adjustment', 'write_off'])],
            'quantity' => ['required', 'integer', 'not_in:0', 'between:-1000,1000'],
            'note' => ['nullable', 'string', 'max:200'],
        ]);
        $delta = $data['type'] === 'write_off' ? -abs($data['quantity']) : $data['quantity'];

        return $this->ok($this->inventory->adjust($part, $data['type'], $delta, $request->user()->id, $data['note'] ?? null));
    }

    public function movements(Part $part)
    {
        return $this->ok($part->movements()->with('user:id,name')->paginate($this->perPage()));
    }

    private function validated(Request $request, ?Part $part = null): array
    {
        $storeId = $request->attributes->get('store')->id;
        $req = $part ? 'sometimes' : 'required';

        return $request->validate([
            'category_id' => [$req, 'exists:categories,id'],
            'donor_vehicle_id' => ['nullable', Rule::exists('donor_vehicles', 'id')->where('store_id', $storeId)],
            'sku' => [$req, 'string', 'max:40', Rule::unique('parts')->where('store_id', $storeId)->ignore($part?->id)],
            'title_ar' => [$req, 'string', 'max:150'],
            'title_en' => [$req, 'string', 'max:150'],
            'description_ar' => ['nullable', 'string', 'max:3000'],
            'description_en' => ['nullable', 'string', 'max:3000'],
            'oem_number' => ['nullable', 'string', 'max:60'],
            'condition' => [$req, Rule::in(['like_new', 'excellent', 'good', 'fair', 'needs_inspection'])],
            'side' => ['nullable', Rule::in(['none', 'left', 'right', 'front', 'rear'])],
            'price' => [$req, 'integer', 'min:0'],
            'quantity' => ['sometimes', 'integer', 'min:0', 'max:1000'],
            'low_stock_threshold' => ['sometimes', 'integer', 'min:0'],
            'warranty_days' => ['sometimes', 'integer', 'min:0', 'max:365'],
            'weight_g' => ['nullable', 'integer', 'min:0'],
            'status' => ['sometimes', Rule::in(['draft', 'active'])],
            'compatibilities' => ['sometimes', 'array', 'max:50'],
            'compatibilities.*.vehicle_model_id' => ['required', 'exists:vehicle_models,id'],
            'compatibilities.*.year_from' => ['required', 'integer', 'between:1960,2100'],
            'compatibilities.*.year_to' => ['required', 'integer', 'gte:compatibilities.*.year_from'],
            'compatibilities.*.engine_id' => ['nullable', 'exists:engines,id'],
        ]);
    }
}
