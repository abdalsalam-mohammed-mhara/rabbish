<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

class VerificationCodeMail extends Mailable
{
    public function __construct(public readonly string $code, public readonly int $minutes) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: "رمز التحقق من رابش: {$this->code}");
    }

    public function content(): Content
    {
        return new Content(htmlString: <<<HTML
            <div dir="rtl" style="font-family:Tahoma,Arial,sans-serif;max-width:460px;margin:auto;padding:28px;color:#15171A">
              <h2 style="margin:0 0 12px">رمز التحقق</h2>
              <p style="margin:0 0 18px">استخدم هذا الرمز لإكمال تسجيلك في رابش. صالح لمدة {$this->minutes} دقائق.</p>
              <p dir="ltr" style="font-size:34px;font-weight:bold;letter-spacing:10px;background:#FDEEE4;border-radius:12px;padding:16px;text-align:center;margin:0">{$this->code}</p>
              <p style="color:#80848B;font-size:13px;margin:18px 0 0">إذا لم تطلب هذا الرمز فتجاهل الرسالة ولا تشاركه مع أحد.</p>
            </div>
            HTML);
    }
}
