<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\CatalogController;
use App\Http\Middleware\ApiToken;
use App\Models\Editorial;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->middleware('throttle:120,1')->group(function () {
    Route::get('/catalog', [CatalogController::class, 'index']);
    Route::get('/catalog/{id}', [CatalogController::class, 'show']);
    Route::post('/catalog/{id}/playback', [CatalogController::class, 'playback']);
    Route::get('/cinema', [CatalogController::class, 'feed']);
    Route::post('/otp/request', [AuthController::class, 'requestOtp'])->middleware('throttle:6,1');
    Route::post('/otp/verify', [AuthController::class, 'verifyOtp'])->middleware('throttle:20,1');
    Route::post('/flow/{kind}', [AuthController::class, 'createFlow'])->whereIn('kind', ['google', 'device'])->middleware('throttle:10,1');
    Route::post('/flow/poll/status', [AuthController::class, 'poll']);
    Route::post('/device/info', fn (Request $r, AuthController $c) => $c->device($r));
    Route::middleware(ApiToken::class)->group(function () {
        Route::post('/me', [AuthController::class, 'me']);
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::post('/device/approve', fn (Request $r, AuthController $c) => $c->device($r, true));
    });
    // Compatibility endpoint for the existing Flutter authentication and editorial screens.
    Route::post('/bridge', function (Request $r, AuthController $auth, CatalogController $catalog) {
        $action = $r->query('action');
        if ($action === 'editorial/list') {
            return ['items' => Editorial::where('status', 'published')->where('kind', $r->input('kind'))->get()];
        }

        return match ($action) {
            'otp/request' => $auth->requestOtp($r),'otp/verify' => $auth->verifyOtp($r),'google/create' => $auth->createFlow($r, 'google'),'device/create' => $auth->createFlow($r),'flow/poll' => $auth->poll($r),'device/info' => $auth->device($r),default => abort(404, 'مسیر نامعتبر است.')
        };
    })->middleware('throttle:30,1');
    Route::post('/account', function (Request $r, AuthController $auth) {
        return match ($r->query('action')) {
            'me' => $auth->me($r),'logout' => $auth->logout($r),'device/approve' => $auth->device($r, true),default => abort(404)
        };
    })->middleware(ApiToken::class);
});
