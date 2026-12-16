<?php

namespace App\Http\Controllers\Store;

use App\Http\Controllers\Controller;
use App\Models\SupportTicket;
use App\Services\Notifier;
use Illuminate\Http\Request;

class TicketController extends Controller
{
    public function __construct(private readonly Notifier $notifier) {}

    public function index(Request $request)
    {
        $storeId = $request->attributes->get('store')->id;

        return $this->ok(SupportTicket::where('store_id', $storeId)->with('customer:id,name,phone', 'messages.sender:id,name,type')
            ->when($request->query('status'), fn ($q, $s) => $q->where('status', $s))->latest('updated_at')->paginate($this->perPage()));
    }

    public function show(Request $request, SupportTicket $ticket)
    {
        abort_unless($ticket->store_id === $request->attributes->get('store')->id, 404);

        return $this->ok($ticket->load('messages.sender:id,name,type', 'customer:id,name,phone'));
    }

    public function reply(Request $request, SupportTicket $ticket)
    {
        abort_unless($ticket->store_id === $request->attributes->get('store')->id, 404);
        $data = $request->validate(['body' => ['required', 'string', 'max:2000'], 'close' => ['boolean']]);
        $msg = $ticket->messages()->create(['sender_user_id' => $request->user()->id, 'body' => $data['body']]);
        $ticket->update(['status' => ($data['close'] ?? false) ? 'closed' : 'answered']);
        $this->notifier->toUsers($ticket->customer, 'ticket.reply', 'رد من المحل', $ticket->subject, ['ticket_id' => $ticket->id]);

        return $this->ok($msg, status: 201);
    }
}
