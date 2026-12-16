<?php

namespace App\Http\Controllers\Admin;

use App\Enums\UserType;
use App\Http\Controllers\Controller;
use App\Models\PlatformSetting;
use App\Models\Store;
use App\Models\SubscriptionPlan;
use App\Models\User;
use App\Services\Notifier;
use App\Services\SubscriptionService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class StoreController extends Controller
{
    public function __construct(private readonly Notifier $notifier, private readonly SubscriptionService $subscriptions) {}

    public function index(Request $request)
    {
        $q = Store::with('owner:id,name,phone', 'subscriptions.plan')
            ->withCount(['parts' => fn ($q) => $q->where('status', 'active'), 'drivers', 'vehicles', 'orders'])
            ->when($request->query('status'), fn ($q, $s) => $q->where('status', $s))
            ->when($request->query('city'), fn ($q, $c) => $q->where('city', $c))
            ->when($request->query('q'), fn ($q, $t) => $q->where(fn ($w) => $w->where('name_ar', 'like', "%$t%")->orWhere('name_en', 'like', "%$t%")))
            ->latest();

        return $this->ok($q->paginate($this->perPage()));
    }

    public function show(Store $store)
    {
        return $this->ok($store->load('owner:id,name,phone,email', 'staff.user:id,name,phone,status')->loadCount('parts', 'drivers', 'vehicles', 'orders'));
    }

    /** Creates the store and its owner account in one go (owner logs into the Store app). */
    public function store(Request $request)
    {
        $data = $request->validate($this->rules() + [
            'owner_name' => ['required', 'string', 'max:80'],
            'owner_phone' => ['required', 'regex:/^\+2189[1-5]\d{7}$/', Rule::unique('users', 'phone')->where('type', 'store_staff')],
            'owner_password' => ['required', 'string', 'min:8'],
            'activate' => ['boolean'],
        ] + ($request->boolean('activate') ? self::planRules() : []));

        $store = DB::transaction(function () use ($data, $request) {
            $owner = User::create(['name' => $data['owner_name'], 'phone' => $data['owner_phone'], 'password' => $data['owner_password'], 'type' => UserType::StoreStaff]);
            $store = Store::create(collect($data)->only(array_keys($this->rules()))->except('commission_rate_bp')->all() + [
                'slug' => Str::slug($data['name_en']).'-'.Str::lower(Str::random(4)),
                'owner_user_id' => $owner->id,
                'status' => ($data['activate'] ?? false) ? 'active' : 'pending',
                'approved_at' => ($data['activate'] ?? false) ? now() : null,
                'commission_rate_bp' => $data['commission_rate_bp'] ?? (int) PlatformSetting::get('commission.default_bp', 500),
            ]);
            $store->staff()->create(['user_id' => $owner->id, 'role' => 'owner']);
            if ($data['activate'] ?? false) {
                $this->grantPlan($store, $data, $request->user());
            }

            return $store;
        });

        return $this->ok($store->load('owner:id,name,phone'), status: 201);
    }

    public function update(Request $request, Store $store)
    {
        $store->update($request->validate(array_map(fn ($r) => array_merge(['sometimes'], $r), $this->rules())));

        return $this->ok($store);
    }

    /** Goes live only together with a subscription: a store without one would never expire. */
    public function approve(Request $request, Store $store)
    {
        abort_unless($store->status === 'pending', 409, __('account.store_not_pending'));
        $data = $request->validate(self::planRules());
        DB::transaction(function () use ($store, $data, $request) {
            $store->update(['status' => 'active', 'approved_at' => now()]);
            $this->grantPlan($store, $data, $request->user());
        });
        $this->notifier->toUsers($store->owner, 'store.approved', 'تم اعتماد المحل', $store->name_ar);

        return $this->ok($store);
    }

    public function suspend(Request $request, Store $store)
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);
        $store->update(['status' => 'suspended', 'suspension_reason' => $data['reason']]);

        return $this->ok($store);
    }

    /** Lifts a suspension. A store that was never approved goes through approve(). */
    public function activate(Store $store)
    {
        abort_unless($store->status === 'suspended', 409, __('account.store_not_suspended'));
        $store->update(['status' => 'active', 'suspension_reason' => null, 'approved_at' => $store->approved_at ?? now()]);

        return $this->ok($store);
    }

    public function performance(Store $store)
    {
        $sold = ['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed'];
        $orders = $store->orders()->where('placed_at', '>=', now()->subDays(29));

        return $this->ok([
            'orders_30d' => (clone $orders)->count(),
            'revenue_30d' => (int) (clone $orders)->whereIn('status', $sold)->sum('subtotal'),
            'acceptance_rate' => round((clone $orders)->whereIn('status', $sold)->count() / max(1, (clone $orders)->whereNot('status', 'pending')->count()) * 100, 1),
            'avg_accept_minutes' => (int) (clone $orders)->whereNotNull('accepted_at')->selectRaw('AVG('.\App\Support\Sql::minutesBetween('placed_at', 'accepted_at').') m')->value('m'),
            'delivery_success_rate' => round(
                $store->hasMany(\App\Models\Delivery::class)->where('status', 'delivered')->count()
                / max(1, $store->hasMany(\App\Models\Delivery::class)->whereIn('status', ['delivered', 'failed'])->count()) * 100, 1),
            'daily' => (clone $orders)->selectRaw('DATE(placed_at) day, COUNT(*) orders, SUM(subtotal) revenue')->groupBy('day')->orderBy('day')->get(),
        ]);
    }

    private static function planRules(): array
    {
        return ['plan_id' => ['required', 'exists:subscription_plans,id']] + SubscriptionController::paymentRules();
    }

    private function grantPlan(Store $store, array $data, User $by): void
    {
        $this->subscriptions->grant($store, SubscriptionPlan::findOrFail($data['plan_id']),
            collect($data)->only(['amount_paid', 'payment_method', 'payment_reference', 'note'])->all(), $by);
    }

    private function rules(): array
    {
        return [
            'name_ar' => ['required', 'string', 'max:100'],
            'name_en' => ['required', 'string', 'max:100'],
            'phone' => ['required', 'string', 'max:20'],
            'city' => ['required', 'string', 'max:60'],
            'address' => ['nullable', 'string', 'max:255'],
            'lat' => ['required', 'numeric', 'between:19,34'],
            'lng' => ['required', 'numeric', 'between:9,26'],
            'commercial_reg_no' => ['nullable', 'string', 'max:40'],
            'commission_rate_bp' => ['nullable', 'integer', 'between:0,5000'],
        ];
    }
}
