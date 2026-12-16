<?php

namespace App\Http\Controllers\Customer;

use App\Http\Controllers\Controller;
use App\Models\CustomerAddress;
use Illuminate\Http\Request;

class AddressController extends Controller
{
    private const RULES = [
        'label' => ['required', 'string', 'max:40'],
        'city' => ['required', 'string', 'max:60'],
        'district' => ['nullable', 'string', 'max:80'],
        'street' => ['nullable', 'string', 'max:255'],
        'landmark' => ['nullable', 'string', 'max:255'],
        'lat' => ['required', 'numeric', 'between:19,34'],   // Libya bounding box
        'lng' => ['required', 'numeric', 'between:9,26'],
        'is_default' => ['boolean'],
    ];

    public function index(Request $request)
    {
        return $this->ok($request->user()->addresses()->orderByDesc('is_default')->get());
    }

    public function store(Request $request)
    {
        $data = $request->validate(self::RULES);
        $address = $request->user()->addresses()->create($data);
        $this->syncDefault($request, $address);

        return $this->ok($address, status: 201);
    }

    public function update(Request $request, CustomerAddress $address)
    {
        abort_unless($address->user_id === $request->user()->id, 404);
        $address->update($request->validate(array_map(fn ($r) => array_merge(['sometimes'], $r), self::RULES)));
        $this->syncDefault($request, $address);

        return $this->ok($address);
    }

    public function destroy(Request $request, CustomerAddress $address)
    {
        abort_unless($address->user_id === $request->user()->id, 404);
        $address->delete();

        return $this->ok(['deleted' => true]);
    }

    private function syncDefault(Request $request, CustomerAddress $address): void
    {
        if ($address->is_default || $request->user()->addresses()->count() === 1) {
            $request->user()->addresses()->whereKeyNot($address->id)->update(['is_default' => false]);
            $address->update(['is_default' => true]);
        }
    }
}
