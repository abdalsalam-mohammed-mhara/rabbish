<?php

namespace App\Http\Controllers\Customer;

use App\Http\Controllers\Controller;
use App\Models\PlatformSetting;
use App\Services\CheckoutService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class CheckoutController extends Controller
{
    public function __construct(private readonly CheckoutService $checkout) {}

    public function quote(Request $request)
    {
        [$items, $address] = $this->input($request);

        return $this->ok($this->checkout->quote($items, $address));
    }

    public function store(Request $request)
    {
        [$items, $address] = $this->input($request);
        $data = $request->validate([
            'payment_method' => ['required', Rule::in(PlatformSetting::get('payments.methods', ['cash_on_delivery']))],
            'note' => ['nullable', 'string', 'max:500'],
        ]);

        $checkout = $this->checkout->place($request->user(), $items, $address, $data['payment_method'], $data['note'] ?? null);

        return $this->ok($checkout, status: 201);
    }

    private function input(Request $request): array
    {
        $data = $request->validate([
            'items' => ['required', 'array', 'min:1', 'max:50'],
            'items.*.part_id' => ['required', 'integer', 'distinct'],
            'items.*.quantity' => ['required', 'integer', 'min:1', 'max:20'],
            'address_id' => ['required', 'integer'],
        ]);
        $address = $request->user()->addresses()->findOrFail($data['address_id']);

        return [$data['items'], $address];
    }
}
