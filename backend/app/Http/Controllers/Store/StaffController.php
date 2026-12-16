<?php

namespace App\Http\Controllers\Store;

use App\Enums\UserType;
use App\Http\Controllers\Controller;
use App\Models\StoreStaff;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class StaffController extends Controller
{
    public function index()
    {
        return $this->ok(StoreStaff::with('user:id,name,phone,email,status,last_login_at')->get());
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:80'],
            'phone' => ['required', 'regex:/^\+2189[1-5]\d{7}$/', Rule::unique('users', 'phone')->where('type', 'store_staff')],
            'email' => ['nullable', 'email', Rule::unique('users', 'email')->where('type', 'store_staff')],
            'password' => ['required', 'string', 'min:8'],
            'role' => ['required', Rule::in($this->assignableRoles($request))],
        ]);

        $staff = DB::transaction(function () use ($data, $request) {
            $user = User::create(collect($data)->only(['name', 'phone', 'email', 'password'])->all() + ['type' => UserType::StoreStaff]);

            return $request->attributes->get('store')->staff()->create(['user_id' => $user->id, 'role' => $data['role']]);
        });

        return $this->ok($staff->load('user:id,name,phone,email'), status: 201);
    }

    public function update(Request $request, StoreStaff $staff)
    {
        $this->guardTarget($request, $staff);
        $data = $request->validate([
            'role' => ['sometimes', Rule::in($this->assignableRoles($request))],
            'status' => ['sometimes', Rule::in(['active', 'suspended'])],
            'password' => ['sometimes', 'string', 'min:8'],
        ]);
        if (isset($data['role'])) {
            $staff->update(['role' => $data['role']]);
        }
        $staff->user->update(collect($data)->only(['status', 'password'])->all());
        if (($data['status'] ?? null) === 'suspended') {
            $staff->user->tokens()->delete();
        }

        return $this->ok($staff->fresh('user:id,name,phone,status'));
    }

    public function destroy(Request $request, StoreStaff $staff)
    {
        $this->guardTarget($request, $staff);
        $staff->user->tokens()->delete();
        $staff->user->update(['status' => 'suspended']);
        $staff->delete();

        return $this->ok(['removed' => true]);
    }

    /** Managers can't create/modify owners or other managers. */
    private function assignableRoles(Request $request): array
    {
        return $request->user()->staff->role === 'owner' ? ['manager', 'inventory', 'sales'] : ['inventory', 'sales'];
    }

    private function guardTarget(Request $request, StoreStaff $staff): void
    {
        abort_if($staff->user_id === $request->user()->id, 422, 'You cannot modify your own account here.');
        abort_if($staff->role === 'owner', 403, 'Owner accounts are managed by the platform administrator.');
        abort_if($staff->role === 'manager' && $request->user()->staff->role !== 'owner', 403);
    }
}
