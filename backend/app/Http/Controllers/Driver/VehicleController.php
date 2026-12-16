<?php

namespace App\Http\Controllers\Driver;

use App\Http\Controllers\Controller;
use App\Models\Driver;
use App\Models\VehicleInspection;
use App\Models\VehicleIssue;
use App\Services\Notifier;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class VehicleController extends Controller
{
    public function __construct(private readonly Notifier $notifier) {}

    public function show(Request $request)
    {
        $driver = $this->driver($request);
        abort_unless($driver->vehicle, 404, 'No vehicle assigned.');

        return $this->ok($driver->vehicle->load(['inspections' => fn ($q) => $q->limit(5), 'issues' => fn ($q) => $q->where('status', '!=', 'resolved')]));
    }

    public function inspect(Request $request)
    {
        $driver = $this->driver($request);
        abort_unless($driver->current_vehicle_id, 422, 'No vehicle assigned.');
        $data = $request->validate([
            'phase' => ['required', Rule::in(['pre_shift', 'post_shift'])],
            'odometer_km' => ['nullable', 'integer', 'min:0'],
            'fuel_level' => ['nullable', 'integer', 'between:0,100'],
            'checklist' => ['nullable', 'array'],
            'checklist.*' => [Rule::in(['ok', 'issue', 'na'])],
            'notes' => ['nullable', 'string', 'max:1000'],
            'photos' => ['nullable', 'array', 'max:6'], 'photos.*' => ['image', 'max:8192'],
        ]);
        $paths = collect($request->file('photos', []))->map(fn ($f) => $f->store("stores/{$driver->store_id}/inspections"))->all();

        $inspection = VehicleInspection::create(collect($data)->except('photos')->all() + [
            'fleet_vehicle_id' => $driver->current_vehicle_id, 'driver_id' => $driver->id, 'photo_paths' => $paths,
        ]);
        if (! empty($data['odometer_km'])) {
            $driver->vehicle->update(['odometer_km' => max($driver->vehicle->odometer_km, $data['odometer_km'])]);
        }

        return $this->ok($inspection, status: 201);
    }

    public function reportIssue(Request $request)
    {
        $driver = $this->driver($request);
        abort_unless($driver->current_vehicle_id, 422, 'No vehicle assigned.');
        $data = $request->validate([
            'kind' => ['required', Rule::in(['mechanical', 'fuel', 'tyre', 'accident', 'electrical', 'other'])],
            'severity' => ['required', Rule::in(['low', 'medium', 'high'])],
            'description' => ['required', 'string', 'max:2000'],
            'photos' => ['nullable', 'array', 'max:6'], 'photos.*' => ['image', 'max:8192'],
        ]);
        $paths = collect($request->file('photos', []))->map(fn ($f) => $f->store("stores/{$driver->store_id}/issues"))->all();

        $issue = VehicleIssue::create(collect($data)->except('photos')->all() + [
            'fleet_vehicle_id' => $driver->current_vehicle_id, 'driver_id' => $driver->id, 'photo_paths' => $paths,
        ]);
        if ($data['severity'] === 'high') {
            $driver->vehicle->update(['status' => 'maintenance']);
        }
        $this->notifier->toStore($driver->store_id, 'fleet.manage', 'vehicle.issue',
            "بلاغ عطل — {$driver->vehicle->plate_no}", "{$driver->user->name}: {$data['description']}", ['issue_id' => $issue->id]);

        return $this->ok($issue, status: 201);
    }

    private function driver(Request $request): Driver
    {
        return Driver::with('vehicle', 'user')->where('user_id', $request->user()->id)->firstOrFail();
    }
}
