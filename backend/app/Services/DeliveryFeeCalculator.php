<?php

namespace App\Services;

use App\Exceptions\DomainRuleException;
use App\Models\PlatformSetting;
use App\Models\Store;

/** fee = store.base + store.per_km × road-distance estimate (haversine × 1.3). Money in dirhams. */
class DeliveryFeeCalculator
{
    public function quote(Store $store, float $lat, float $lng): array
    {
        $km = round($this->haversineKm((float) $store->lat, (float) $store->lng, $lat, $lng) * 1.3, 2);
        $maxKm = PlatformSetting::get('delivery.max_km', config('rabbish.defaults.delivery_max_km'));

        if ($km > $maxKm) {
            throw new DomainRuleException("Address is outside {$store->name_en}'s delivery range ({$maxKm} km).", 'out_of_range', 422);
        }

        $fee = $store->delivery_base_fee + (int) round($km * $store->delivery_per_km_fee);

        // Round up to the nearest 0.500 LYD for cash friendliness.
        return ['distance_km' => $km, 'fee' => (int) (ceil($fee / 500) * 500)];
    }

    public function haversineKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $r = 6371;
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) ** 2 + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;

        return $r * 2 * atan2(sqrt($a), sqrt(1 - $a));
    }
}
