<?php

namespace App\Http\Controllers\Customer;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ProfileController extends Controller
{
    public function show(Request $request)
    {
        return $this->ok($request->user()->load('addresses', 'vehicles.vehicleModel.make', 'vehicles.engine'));
    }

    public function update(Request $request)
    {
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:80'],
            'email' => ['sometimes', 'nullable', 'email', Rule::unique('users')->where('type', 'customer')->ignore($request->user()->id)],
            'locale' => ['sometimes', Rule::in(['ar', 'en'])],
        ]);
        $request->user()->update($data);

        return $this->ok($request->user()->fresh());
    }
}
