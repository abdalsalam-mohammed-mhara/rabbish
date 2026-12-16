<?php

namespace App\Http\Controllers\Customer;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Part;
use App\Models\SupportTicket;
use App\Services\Notifier;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** Contact store · report order problem · product inquiry. */
class TicketController extends Controller
{
    public function __construct(private readonly Notifier $notifier) {}

    public function index(Request $request)
    {
        return $this->ok(SupportTicket::where('customer_id', $request->user()->id)->with('store:id,name_ar,name_en')->latest()->paginate($this->perPage()));
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'kind' => ['required', Rule::in(['inquiry', 'order_problem', 'general'])],
            'subject' => ['required', 'string', 'max:150'],
            'body' => ['required', 'string', 'max:2000'],
            'order_id' => ['nullable', 'integer', 'required_if:kind,order_problem'],
            'part_id' => ['nullable', 'integer'],
            'store_id' => ['nullable', 'integer'],
        ]);

        $storeId = $data['store_id'] ?? null;
        if (! empty($data['order_id'])) {
            $order = Order::where('customer_id', $request->user()->id)->findOrFail($data['order_id']);
            $storeId = $order->store_id;
        } elseif (! empty($data['part_id'])) {
            $storeId = Part::findOrFail($data['part_id'])->store_id;
        }

        $ticket = SupportTicket::create([
            'customer_id' => $request->user()->id,
            'store_id' => $storeId,
            'order_id' => $data['order_id'] ?? null,
            'part_id' => $data['part_id'] ?? null,
            'kind' => $data['kind'],
            'subject' => $data['subject'],
        ]);
        $ticket->messages()->create(['sender_user_id' => $request->user()->id, 'body' => $data['body']]);

        if ($storeId) {
            $this->notifier->toStore($storeId, 'support.reply', 'ticket.new', 'استفسار جديد', $data['subject'], ['ticket_id' => $ticket->id]);
        }

        return $this->ok($ticket->load('messages'), status: 201);
    }

    public function show(Request $request, SupportTicket $ticket)
    {
        abort_unless($ticket->customer_id === $request->user()->id, 404);

        return $this->ok($ticket->load('messages.sender:id,name,type', 'store:id,name_ar,name_en'));
    }

    public function reply(Request $request, SupportTicket $ticket)
    {
        abort_unless($ticket->customer_id === $request->user()->id, 404);
        $data = $request->validate(['body' => ['required', 'string', 'max:2000']]);
        $msg = $ticket->messages()->create(['sender_user_id' => $request->user()->id, 'body' => $data['body']]);
        $ticket->update(['status' => 'open']);
        if ($ticket->store_id) {
            $this->notifier->toStore($ticket->store_id, 'support.reply', 'ticket.new', 'رسالة جديدة من زبون', $ticket->subject, ['ticket_id' => $ticket->id]);
        }

        return $this->ok($msg, status: 201);
    }
}
