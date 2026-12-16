<?php

namespace App\Http\Controllers\Store;

use App\Http\Controllers\Controller;
use App\Models\DonorVehicle;
use Illuminate\Http\Request;

/** The salvaged / dismantled cars a store harvests parts from. */
class DonorVehicleController extends Controller
{
    private const RULES = [
        'vehicle_model_id' => ['required', 'exists:vehicle_models,id'],
        'year' => ['required', 'integer', 'between:1960,2100'],
        'engine_id' => ['nullable', 'exists:engines,id'],
        'chassis_no' => ['nullable', 'string', 'max:30'],
        'color' => ['nullable', 'string', 'max:30'],
        'mileage_km' => ['nullable', 'integer', 'min:0'],
        'origin' => ['nullable', 'string', 'max:40'],
        'damage_notes' => ['nullable', 'string', 'max:2000'],
        'acquired_at' => ['nullable', 'date'],
    ];

    public function index()
    {
        return $this->ok(DonorVehicle::with('vehicleModel.make', 'engine')->withCount('parts')->latest()->paginate($this->perPage()));
    }

    public function store(Request $request)
    {
        $donor = $request->attributes->get('store')->hasMany(DonorVehicle::class)->create($request->validate(self::RULES));

        return $this->ok($donor->load('vehicleModel.make'), status: 201);
    }

    public function update(Request $request, DonorVehicle $donorVehicle)
    {
        $donorVehicle->update($request->validate(array_map(fn ($r) => array_merge(['sometimes'], $r), self::RULES)));

        return $this->ok($donorVehicle->load('vehicleModel.make'));
    }
}
