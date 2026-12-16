<?php

namespace App\Http\Controllers\Store;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;

class SettingsController extends Controller
{
    public function show(Request $request)
    {
        return $this->ok($request->attributes->get('store'));
    }

    public function update(Request $request)
    {
        $store = $request->attributes->get('store');
        $store->update($request->validate([
            'name_ar' => ['sometimes', 'string', 'max:100'],
            'name_en' => ['sometimes', 'string', 'max:100'],
            'phone' => ['sometimes', 'string', 'max:20'],
            'address' => ['sometimes', 'nullable', 'string', 'max:255'],
            'lat' => ['sometimes', 'numeric', 'between:19,34'],
            'lng' => ['sometimes', 'numeric', 'between:9,26'],
            'delivery_base_fee' => ['sometimes', 'integer', 'min:0'],
            'delivery_per_km_fee' => ['sometimes', 'integer', 'min:0'],
            'cancellation_window_min' => ['sometimes', 'integer', 'between:0,1440'],
            'requires_delivery_photo' => ['sometimes', 'boolean'],
            'opening_hours' => ['sometimes', 'array'],
        ]));

        return $this->ok($store);
    }
}
