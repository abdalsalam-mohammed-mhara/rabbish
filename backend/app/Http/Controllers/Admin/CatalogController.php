<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Engine;
use App\Models\Make;
use App\Models\VehicleModel;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** Global taxonomy: categories, makes, models, engines. */
class CatalogController extends Controller
{
    private const MAP = [
        'categories' => Category::class,
        'makes' => Make::class,
        'models' => VehicleModel::class,
        'engines' => Engine::class,
    ];

    public function index(Request $request, string $resource)
    {
        $model = self::MAP[$resource];
        $q = $model::query()
            ->when($resource === 'categories', fn ($q) => $q->withCount('children'))
            ->when($resource === 'makes', fn ($q) => $q->withCount('models'))
            ->when($resource === 'models', fn ($q) => $q->with('make:id,name_en,name_ar')->withCount('engines')
                ->when($request->query('make_id'), fn ($q, $m) => $q->where('make_id', $m)))
            ->when($resource === 'engines', fn ($q) => $q->when($request->query('vehicle_model_id'), fn ($q, $m) => $q->where('vehicle_model_id', $m)));

        return $this->ok($q->get());
    }

    public function store(Request $request, string $resource)
    {
        $model = self::MAP[$resource];

        return $this->ok($model::create($request->validate($this->rules($resource))), status: 201);
    }

    public function update(Request $request, string $resource, int $id)
    {
        $record = self::MAP[$resource]::findOrFail($id);
        $record->update($request->validate(array_map(fn ($r) => array_merge(['sometimes'], $r), $this->rules($resource))));

        return $this->ok($record);
    }

    public function destroy(string $resource, int $id)
    {
        $record = self::MAP[$resource]::findOrFail($id);
        // Soft-retire instead of deleting when the record is in use.
        if (in_array($resource, ['categories', 'makes'], true)) {
            $record->update(['is_active' => false]);
        } else {
            $record->delete();
        }

        return $this->ok(['deleted' => true]);
    }

    private function rules(string $resource): array
    {
        return match ($resource) {
            'categories' => [
                'parent_id' => ['nullable', 'exists:categories,id'],
                'name_ar' => ['required', 'string', 'max:80'], 'name_en' => ['required', 'string', 'max:80'],
                'icon' => ['nullable', 'string', 'max:40'], 'sort' => ['nullable', 'integer'], 'is_active' => ['boolean'],
            ],
            'makes' => [
                'name_ar' => ['required', 'string', 'max:60'], 'name_en' => ['required', 'string', 'max:60'],
                'country' => ['nullable', 'string', 'max:40'], 'is_active' => ['boolean'],
            ],
            'models' => [
                'make_id' => ['required', 'exists:makes,id'],
                'name_ar' => ['required', 'string', 'max:60'], 'name_en' => ['required', 'string', 'max:60'],
                'body_type' => ['nullable', 'string', 'max:20'],
                'year_from' => ['required', 'integer', 'between:1960,2100'], 'year_to' => ['nullable', 'integer', 'gte:year_from'],
            ],
            'engines' => [
                'vehicle_model_id' => ['required', 'exists:vehicle_models,id'],
                'code' => ['required', 'string', 'max:30'], 'displacement_cc' => ['nullable', 'integer'],
                'fuel' => ['required', Rule::in(['petrol', 'diesel', 'hybrid', 'electric'])],
                'cylinders' => ['nullable', 'integer'], 'transmission' => ['nullable', 'string', 'max:20'],
            ],
        };
    }
}
