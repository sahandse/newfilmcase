<?php

namespace App\Http\Controllers;

use App\Models\User;
use Google\Client as GoogleClient;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Str;

class AuthController
{
    private function session(User $user): array
    {
        $token = Str::random(64);
        DB::table('api_tokens')->insert(['user_id' => $user->id, 'hash' => hash('sha256', $token), 'expires_at' => now()->addDays(30)]);

        return ['token' => $token, 'user' => $this->profile($user)];
    }

    private function profile(User $u): array
    {
        return ['id' => (string) $u->id, 'name' => $u->name, 'email' => $u->email, 'phone' => $u->phone, 'is_admin' => (bool) $u->is_admin];
    }

    public function requestOtp(Request $r): array
    {
        $d = $r->validate(['channel' => 'required|in:sms,email', 'target' => 'required|string|max:254']);
        $channel = $d['channel'];
        $target = $channel === 'email' ? strtolower($d['target']) : $d['target'];
        abort_unless($channel === 'sms' ? preg_match('/^09[0-9]{9}$/D', $target) : filter_var($target, FILTER_VALIDATE_EMAIL), 422, 'شماره یا ایمیل معتبر نیست.');
        $key = 'otp:'.hash('sha256', $channel.$target);
        abort_if(RateLimiter::tooManyAttempts($key, 1), 429, 'برای ارسال مجدد یک دقیقه صبر کنید.');
        RateLimiter::hit($key, 60);
        $code = (string) random_int(100000, 999999);
        if ($channel === 'sms') {
            abort_unless(config('filmcase.sms_username') && config('filmcase.sms_password') && config('filmcase.sms_body'), 503, 'ملی‌پیامک تنظیم نشده است.');
            $response = Http::asForm()->timeout(20)->post('https://rest.payamak-panel.com/api/SendSMS/BaseServiceNumber', ['username' => config('filmcase.sms_username'), 'password' => config('filmcase.sms_password'), 'text' => $code, 'to' => $target, 'bodyId' => config('filmcase.sms_body')])->throw()->json();
            abort_unless((int) ($response['RetStatus'] ?? 0) === 1 && (float) ($response['Value'] ?? 0) > 0, 502, 'ارسال پیامک پذیرفته نشد.');
        } else {
            abort_if(in_array(config('mail.default'), ['log', 'array']), 503, 'سرویس ایمیل واقعی تنظیم نشده است.');
            Mail::raw('کد ورود به فیلم کیس: '.$code, fn ($m) => $m->to($target)->subject('کد ورود فیلم کیس'));
        }
        $id = (string) Str::uuid();
        DB::table('otp_challenges')->insert(['id' => $id, 'channel' => $channel, 'target' => $target, 'hash' => Hash::make($code), 'expires_at' => now()->addMinutes(2)]);

        return ['id' => $id, 'expires_in' => 120, 'resend_after' => 60];
    }

    public function verifyOtp(Request $r): array
    {
        $d = $r->validate(['id' => 'required|uuid', 'code' => 'required|digits:6']);
        $user = DB::transaction(function () use ($d) {
            $c = DB::table('otp_challenges')->where('id', $d['id'])->lockForUpdate()->first();
            if (! $c || $c->consumed || now()->gte($c->expires_at) || $c->attempts >= 5) {
                return null;
            }
            DB::table('otp_challenges')->where('id', $c->id)->increment('attempts');
            if (! Hash::check($d['code'], $c->hash)) {
                return null;
            }
            DB::table('otp_challenges')->where('id', $c->id)->update(['consumed' => true]);

            return User::firstOrCreate(['provider' => $c->channel, 'subject' => $c->target], ['name' => 'کاربر فیلم کیس', ($c->channel === 'sms' ? 'phone' : 'email') => $c->target, 'password' => Str::random(64)]);
        });
        abort_unless($user, 401, 'کد نامعتبر یا منقضی است.');

        return $this->session($user);
    }

    public function me(Request $r): array
    {
        return ['user' => $this->profile($r->user())];
    }

    public function logout(Request $r): array
    {
        DB::table('api_tokens')->where('hash', hash('sha256', $r->bearerToken()))->delete();

        return ['ok' => true];
    }

    public function createFlow(Request $r, string $kind = 'device'): array
    {
        abort_unless(in_array($kind, ['google', 'device']), 404);
        if ($kind === 'google') {
            $this->google();
        }
        $id = (string) Str::uuid();
        $secret = Str::random(64);
        $code = strtoupper(bin2hex(random_bytes(4)));
        DB::table('auth_flows')->insert(['id' => $id, 'kind' => $kind, 'secret_hash' => hash('sha256', $secret), 'code' => $code, 'expires_at' => now()->addMinutes(5)]);

        return ['id' => $id, 'secret' => $secret, 'user_code' => $code, 'expires_in' => 300, 'url' => $kind === 'google' ? url('/auth/google/start').'?id='.$id.'&launch='.$secret : url('/site/app/').'?activate='.$code];
    }

    public function poll(Request $r): array
    {
        $d = $r->validate(['id' => 'required|uuid', 'secret' => 'required|string|max:128']);

        return DB::transaction(function () use ($d) {
            $f = DB::table('auth_flows')->where('id', $d['id'])->lockForUpdate()->first();
            abort_unless($f && ! $f->consumed && now()->lt($f->expires_at) && hash_equals($f->secret_hash, hash('sha256', $d['secret'])), 401, 'درخواست ورود منقضی است.');
            if (! $f->user_id) {
                return ['status' => 'pending'];
            }DB::table('auth_flows')->where('id', $f->id)->update(['consumed' => true]);

            return ['status' => 'approved', ...$this->session(User::findOrFail($f->user_id))];
        });
    }

    public function device(Request $r, bool $approve = false): array
    {
        $d = $r->validate(['code' => 'required|string|size:8']);

        return DB::transaction(function () use ($d, $r, $approve) {
            $f = DB::table('auth_flows')->where('code', strtoupper($d['code']))->where('kind', 'device')->lockForUpdate()->first();
            abort_unless($f && ! $f->consumed && ! $f->user_id && now()->lt($f->expires_at), 404, 'کد دستگاه منقضی یا نامعتبر است.');
            if ($approve) {
                DB::table('auth_flows')->where('id', $f->id)->update(['user_id' => $r->user()->id]);
            }

return ['ok' => true, 'user_code' => $f->code, 'expires_in' => max(0, now()->diffInSeconds($f->expires_at, false))];
        });
    }

    private function google(): GoogleClient
    {
        abort_unless(config('filmcase.google_id') && config('filmcase.google_secret'), 503, 'ورود گوگل تنظیم نشده است.');
        $c = new GoogleClient;
        $c->setClientId(config('filmcase.google_id'));
        $c->setClientSecret(config('filmcase.google_secret'));
        $c->setRedirectUri(url('/auth/google/callback'));
        $c->addScope(['openid', 'email', 'profile']);

        return $c;
    }

    public function googleStart(Request $r)
    {
        $f = DB::table('auth_flows')->where('id', $r->query('id'))->where('kind', 'google')->first();
        abort_unless($f && ! $f->consumed && now()->lt($f->expires_at) && hash_equals($f->secret_hash, hash('sha256', (string) $r->query('launch'))), 401);
        $state = Str::random(64);
        $nonce = Str::random(64);
        $verifier = Str::random(64);
        $r->session()->regenerate();
        $r->session()->put('google', ['id' => $f->id, 'state' => $state, 'nonce' => $nonce, 'verifier' => $verifier]);
        $c = $this->google();
        $c->setState($state);

        return redirect()->away($c->createAuthUrl().'&nonce='.$nonce.'&code_challenge_method=S256&code_challenge='.rtrim(strtr(base64_encode(hash('sha256', $verifier, true)), '+/', '-_'), '='));
    }

    public function googleCallback(Request $r)
    {
        $s = $r->session()->pull('google');
        abort_unless($s && hash_equals($s['state'], (string) $r->query('state')) && ! $r->has('error'), 401);
        $c = $this->google();
        $token = $c->fetchAccessTokenWithAuthCode((string) $r->query('code'), $s['verifier']);
        $claims = $c->verifyIdToken($token['id_token'] ?? '');
        abort_unless($claims && hash_equals($s['nonce'], $claims['nonce'] ?? '') && ($claims['email_verified'] ?? false), 401);
        DB::transaction(function () use ($s, $claims) {
            $f = DB::table('auth_flows')->where('id', $s['id'])->lockForUpdate()->first();
            abort_unless($f && ! $f->consumed && ! $f->user_id && now()->lt($f->expires_at), 401);
            $u = User::firstOrCreate(['provider' => 'google', 'subject' => $claims['sub']], ['name' => $claims['name'] ?? 'کاربر فیلم کیس', 'email' => $claims['email'], 'password' => Str::random(64)]);
            DB::table('auth_flows')->where('id',$f->id)->update(['user_id' => $u->id]);
        });

        return response('<html lang="fa" dir="rtl"><meta charset="utf-8"><title>فیلم کیس</title><body style="background:#0B0B0D;color:#FF6A00;font:24px Tahoma;padding:40px">ورود تأیید شد؛ به برنامه برگردید.</body></html>');
    }
}
