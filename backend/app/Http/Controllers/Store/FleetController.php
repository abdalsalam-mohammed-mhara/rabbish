<?php

namespace App\Http\Controllers\Store;

use App\Enums\UserType;
use App\Http\Controllers\Controller;
use App\Models\Announcement;
use App\Models\Delivery;
use App\Models\Driver;
use App\Models\FleetVehicle;
use App\Models\User;
use App\Models\VehicleAssignment;
use App\Models\VehicleIssue;
use App\Services\Notifier;
use App\Services\SubscriptionService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/** Store-owned fleet: vehicles, drivers, assignments, live map. */
class FleetController extends Controller
{
    public function __construct(private readonly Notifier $notifier, private readonly SubscriptionService $subscriptions) {}

    public function live()
    {
        $drivers = Driver::with(['user:id,name,phone', 'vehicle:id,plate_no,type,make,model',
            'deliveries' => fn ($d) => $d->whereIn('status', ['assigned', 'acknowledged', 'preparing', 'picked_up', 'on_the_way'])->with('order:id,number,address')])
            ->whereIn('status', ['available', 'on_delivery'])->get();

        return $this->ok($drivers);
    }

    public function deliveries(Request $request)
    {
        $q = Delivery::with(['order:id,number,total,address', 'driver.user:id,name', 'vehicle:id,plate_no'])
            ->when($request->query('status'), fn ($q, $s) => $q->whereIn('status', explode(',', $s)))
            ->when($request->query('driver_id'), fn ($q, $d) => $q->where('driver_id', $d))
            ->latest('assigned_at');

        return $this->ok($q->paginate($this->perPage()));
    }

    public function vehicles()
    {
        return $this->ok(FleetVehicle::with('driver.user:id,name')->withCount(['issues as open_issues_count' => fn ($q) => $q->where('status', '!=', 'resolved')])->get());
    }

    public function drivers()
    {
        return $this->ok(Driver::with('user:id,name,phone,status', 'vehicle:id,plate_no,type')
            ->withCount(['deliveries as delivered_count' => fn ($q) => $q->where('status', 'delivered')])->get());
    }

    public function issues()
    {
        return $this->ok(VehicleIssue::with('vehicle:id,plate_no', 'driver.user:id,name')->latest()->paginate($this->perPage()));
    }

    public function storeVehicle(Request $request)
    {
        $vehicle = $request->attributes->get('store')->vehicles()->create($this->vehicleRules($request));

        return $this->ok($vehicle, status: 201);
    }

    public function updateVehicle(Request $request, FleetVehicle $vehicle)
    {
        $vehicle->update($this->vehicleRules($request, $vehicle));

        return $this->ok($vehicle);
    }

    /** A store can create its own drivers directly; drivers may also apply themselves and wait for the platform admin. */
    public function storeDriver(Request $request)
    {
        $this->subscriptions->assertCanAddDriver($request->attributes->get('store'));
        $data = $request->validate([
            'name' => ['required', 'string', 'max:80'],
            'phone' => ['required', 'regex:/^\+2189[1-5]\d{7}$/', Rule::unique('users', 'phone')->where('type', 'driver')],
            'password' => ['required', 'string', 'min:8'],
            'license_no' => ['nullable', 'string', 'max:30'],
            'license_expiry' => ['nullable', 'date', 'after:today'],
            'fleet_vehicle_id' => ['nullable', 'integer'],
        ]);

        $driver = DB::transaction(function () use ($data, $request) {
            $user = User::create(['name' => $data['name'], 'phone' => $data['phone'], 'password' => $data['password'], 'type' => UserType::Driver]);
            $driver = $request->attributes->get('store')->drivers()->create([
                'user_id' => $user->id, 'license_no' => $data['license_no'] ?? null, 'license_expiry' => $data['license_expiry'] ?? null,
            ]);
            if (! empty($data['fleet_vehicle_id'])) {
                $this->bindVehicle($driver, FleetVehicle::findOrFail($data['fleet_vehicle_id']), $request->user()->id);
            }

            return $driver;
        });

        return $this->ok($driver->load('user:id,name,phone', 'vehicle'), status: 201);
    }

    public function updateDriver(Request $request, Driver $driver)
    {
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:80'],
            'license_no' => ['sometimes', 'nullable', 'string', 'max:30'],
            'license_expiry' => ['sometimes', 'nullable', 'date'],
            'status' => ['sometimes', Rule::in(['off_duty', 'available', 'suspended'])],
            'password' => ['sometimes', 'string', 'min:8'],
        ]);
        $driver->update(collect($data)->only(['license_no', 'license_expiry', 'status'])->all());
        $driver->user->update(collect($data)->only(['name', 'password'])->all()
            + (isset($data['status']) ? ['status' => $data['status'] === 'suspended' ? 'suspended' : 'active'] : []));
        if (($data['status'] ?? null) === 'suspended') {
            $driver->user->tokens()->delete();
        }

        return $this->ok($driver->fresh('user:id,name,phone,status', 'vehicle'));
    }

    public function assignVehicle(Request $request, Driver $driver)
    {
        $data = $request->validate(['fleet_vehicle_id' => ['nullable', 'integer']]);
        $vehicle = $data['fleet_vehicle_id'] ? FleetVehicle::findOrFail($data['fleet_vehicle_id']) : null;
        DB::transaction(fn () => $this->bindVehicle($driver, $vehicle, $request->user()->id));
        if ($vehicle) {
            $this->notifier->toDriver($driver, 'vehicle.assigned', 'تم تعيين مركبة', "{$vehicle->make} {$vehicle->model} — {$vehicle->plate_no}");
        }

        return $this->ok($driver->fresh('vehicle'));
    }

    public function updateIssue(Request $request, VehicleIssue $issue)
    {
        $data = $request->validate(['status' => ['required', Rule::in(['acknowledged', 'resolved'])], 'vehicle_status' => ['nullable', Rule::in(['available', 'maintenance', 'out_of_service'])]]);
        $issue->update(['status' => $data['status'], 'resolved_at' => $data['status'] === 'resolved' ? now() : null]);
        if (! empty($data['vehicle_status'])) {
            $issue->vehicle->update(['status' => $data['vehicle_status']]);
        }

        return $this->ok($issue);
    }

    public function announce(Request $request)
    {
        $data = $request->validate(['title' => ['required', 'string', 'max:120'], 'body' => ['required', 'string', 'max:2000']]);
        $a = Announcement::create($data + ['author_user_id' => $request->user()->id]);
        foreach (Driver::with('user')->where('status', '!=', 'suspended')->get() as $driver) {
            $this->notifier->toDriver($driver, 'announcement', $data['title'], $data['body'], ['announcement_id' => $a->id]);
        }

        return $this->ok($a, status: 201);
    }

    private function bindVehicle(Driver $driver, ?FleetVehicle $vehicle, int $by): void
    {
        VehicleAssignment::where('driver_id', $driver->id)->whereNull('released_at')->update(['released_at' => now()]);
        if ($vehicle) {
            // A vehicle is driven by one driver at a time.
            Driver::where('current_vehicle_id', $vehicle->id)->whereKeyNot($driver->id)->update(['current_vehicle_id' => null]);
            VehicleAssignment::where('fleet_vehicle_id', $vehicle->id)->whereNull('released_at')->update(['released_at' => now()]);
            VehicleAssignment::create(['driver_id' => $driver->id, 'fleet_vehicle_id' => $vehicle->id, 'assigned_by' => $by, 'assigned_at' => now()]);
        }
        $driver->update(['current_vehicle_id' => $vehicle?->id]);
    }

    private function vehicleRules(Request $request, ?FleetVehicle $v = null): array
    {
        $req = $v ? 'sometimes' : 'required';
        $storeId = $request->attributes->get('store')->id;

        return $request->validate([
            'plate_no' => [$req, 'string', 'max:20', Rule::unique('fleet_vehicles')->where('store_id', $storeId)->ignore($v?->id)],
            'type' => [$req, Rule::in(['motorcycle', 'car', 'pickup', 'van', 'truck'])],
            'make' => [$req, 'string', 'max:40'],
            'model' => [$req, 'string', 'max:40'],
            'year' => ['nullable', 'integer', 'between:1980,2100'],
            'color' => ['nullable', 'string', 'max:20'],
            'registration_expiry' => ['nullable', 'date'],
            'insurance_expiry' => ['nullable', 'date'],
            'odometer_km' => ['nullable', 'integer', 'min:0'],
            'max_load_kg' => ['nullable', 'integer', 'min:0'],
            'status' => ['sometimes', Rule::in(['available', 'in_use', 'maintenance', 'out_of_service'])],
        ]);
    }
}
