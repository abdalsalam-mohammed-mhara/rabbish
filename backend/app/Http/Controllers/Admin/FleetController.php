<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Driver;
use App\Models\FleetVehicle;
use Illuminate\Http\Request;

/** Read-only platform-wide view of all stores' fleets. Operations remain with each store. */
class FleetController extends Controller
{
    public function vehicles(Request $request)
    {
        return $this->ok(FleetVehicle::with('store:id,name_ar,name_en', 'driver.user:id,name')
            ->when($request->query('store_id'), fn ($q, $s) => $q->where('store_id', $s))
            ->when($request->query('status'), fn ($q, $s) => $q->where('status', $s))
            ->paginate($this->perPage()));
    }

    public function drivers(Request $request)
    {
        return $this->ok(Driver::with('store:id,name_ar,name_en', 'user:id,name,phone,status', 'vehicle:id,plate_no,type')
            ->withCount(['deliveries as delivered_count' => fn ($q) => $q->where('status', 'delivered')])
            ->when($request->query('store_id'), fn ($q, $s) => $q->where('store_id', $s))
            ->when($request->query('status'), fn ($q, $s) => $q->where('status', $s))
            ->paginate($this->perPage()));
    }

    public function live()
    {
        return $this->ok(Driver::with(['store:id,name_ar,name_en', 'user:id,name', 'vehicle:id,plate_no,type',
            'deliveries' => fn ($d) => $d->whereIn('status', ['picked_up', 'on_the_way'])->with('order:id,number')])
            ->whereIn('status', ['available', 'on_delivery'])->whereNotNull('last_lat')->get());
    }
}
