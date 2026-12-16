<?php

namespace App\Http\Controllers\Customer;

use App\Http\Controllers\Controller;
use App\Models\CustomerVehicle;
use Illuminate\Http\Request;

/** "My garage" — customer's saved vehicles, used to filter compatible parts. */
class GarageController extends Controller
{
    private const RULES = [
        'vehicle_model_id' => ['required', 'exists:vehicle_models,id'],
        'year' => ['required', 'integer', 'between:1960,2100'],
        'engine_id' => ['nullable', 'exists:engines,id'],
        'vin' => ['nullable', 'string', 'size:17'],
        'nickname' => ['nullable', 'string', 'max:40'],
        'is_default' => ['boolean'],
    ];

    public function index(Request $request)
    {
        return $this->ok($request->user()->vehicles()->with('vehicleModel.make', 'engine')->get());
    }

    public function store(Request $request)
    {
        $vehicle = $request->user()->vehicles()->create($request->validate(self::RULES));
        $this->syncDefault($request, $vehicle);

        return $this->ok($vehicle->load('vehicleModel.make', 'engine'), status: 201);
    }

    public function update(Request $request, CustomerVehicle $vehicle)
    {
        abort_unless($vehicle->user_id === $request->user()->id, 404);
        $vehicle->update($request->validate(array_map(fn ($r) => array_merge(['sometimes'], $r), self::RULES)));
        $this->syncDefault($request, $vehicle);

        return $this->ok($vehicle->load('vehicleModel.make', 'engine'));
    }

    public function destroy(Request $request, CustomerVehicle $vehicle)
    {
        abort_unless($vehicle->user_id === $request->user()->id, 404);
        $vehicle->delete();

        return $this->ok(['deleted' => true]);
    }

    private function syncDefault(Request $request, CustomerVehicle $vehicle): void
    {
        if ($vehicle->is_default || $request->user()->vehicles()->count() === 1) {
            $request->user()->vehicles()->whereKeyNot($vehicle->id)->update(['is_default' => false]);
            $vehicle->update(['is_default' => true]);
        }
    }
}
