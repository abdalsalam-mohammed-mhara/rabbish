<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class UserController extends Controller
{
    public function index(Request $request)
    {
        $q = User::with('staff.store:id,name_ar,name_en', 'driver.store:id,name_ar,name_en')
            ->when($request->query('type'), fn ($q, $t) => $q->where('type', $t))
            ->when($request->query('role'), fn ($q, $r) => $q->whereHas('staff', fn ($s) => $s->where('role', $r)))
            ->when($request->query('store_id'), fn ($q, $s) => $q->where(fn ($w) => $w->whereHas('staff', fn ($x) => $x->where('store_id', $s))->orWhereHas('driver', fn ($x) => $x->where('store_id', $s))))
            ->when($request->query('q'), fn ($q, $t) => $q->where(fn ($w) => $w->where('name', 'like', "%$t%")->orWhere('phone', 'like', "%$t%")))
            ->withCount('orders')
            ->latest();

        return $this->ok($q->paginate($this->perPage()));
    }

    public function setStatus(Request $request, User $user)
    {
        abort_if($user->id === $request->user()->id, 422, 'You cannot suspend yourself.');
        $data = $request->validate(['status' => ['required', Rule::in(['active', 'suspended'])]]);
        $user->update($data);
        if ($data['status'] === 'suspended') {
            $user->tokens()->delete();
        }

        return $this->ok($user);
    }
}
