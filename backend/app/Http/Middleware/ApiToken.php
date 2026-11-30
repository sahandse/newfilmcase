<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ApiToken
{
    public function handle(Request $r, Closure $next)
    {
        $token = $r->bearerToken();
        $session = $token ? DB::table('api_tokens')->where('hash', hash('sha256', $token))->where('expires_at', '>', now())->first() : null;
        abort_unless($session, 401, 'ابتدا وارد حساب شوید.');
        $user = User::findOrFail($session->user_id);
        $r->setUserResolver(fn () => $user);

        return $next($r);
    }
}
