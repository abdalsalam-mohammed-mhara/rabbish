<?php

namespace App\Http\Controllers\Customer;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;

/** Shared inbox endpoint (customer & driver apps). */
class NotificationController extends Controller
{
    public function index(Request $request)
    {
        $inbox = $request->user()->inbox()->latest()->paginate($this->perPage());

        return $this->ok($inbox, ['unread' => $request->user()->inbox()->whereNull('read_at')->count()]);
    }

    public function read(Request $request, string $id)
    {
        $q = $request->user()->inbox()->whereNull('read_at');
        $id === 'all' ? $q->update(['read_at' => now()]) : $q->whereKey($id)->update(['read_at' => now()]);

        return $this->ok(['read' => true]);
    }
}
