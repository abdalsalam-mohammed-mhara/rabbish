<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\PlatformSetting;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class SettingsController extends Controller
{
    public function show()
    {
        return $this->ok(PlatformSetting::all()->pluck('value', 'key'));
    }

    public function update(Request $request)
    {
        $data = $request->validate([
            'delivery.max_km' => ['sometimes', 'integer', 'between:1,500'],
            'delivery.default_base_fee' => ['sometimes', 'integer', 'min:0'],
            'delivery.default_per_km_fee' => ['sometimes', 'integer', 'min:0'],
            'delivery.max_attempts' => ['sometimes', 'integer', 'between:1,5'],
            'commission.default_bp' => ['sometimes', 'integer', 'between:0,5000'],
            'payments.methods' => ['sometimes', 'array', 'min:1'],
            'payments.methods.*' => ['in:cash_on_delivery,card,wallet'],
            'orders.reservation_minutes' => ['sometimes', 'integer', 'between:5,240'],
            'notifications.sms_enabled' => ['sometimes', 'boolean'],
            'notifications.push_enabled' => ['sometimes', 'boolean'],
            'policies.returns_ar' => ['sometimes', 'nullable', 'string', 'max:5000'],
            'policies.returns_en' => ['sometimes', 'nullable', 'string', 'max:5000'],
            'policies.terms_ar' => ['sometimes', 'nullable', 'string', 'max:20000'],
            'policies.terms_en' => ['sometimes', 'nullable', 'string', 'max:20000'],
            'general.support_phone' => ['sometimes', 'nullable', 'string', 'max:20'],
            'general.maintenance_mode' => ['sometimes', 'boolean'],
        ]);

        DB::transaction(function () use ($data) {
            // Keys are exactly "group.name"; a list such as payments.methods is one value.
            foreach ($data as $group => $settings) {
                foreach ($settings as $name => $value) {
                    PlatformSetting::updateOrCreate(['key' => "$group.$name"], ['value' => $value ?? '']);
                }
            }
        });

        return $this->show();
    }
}
