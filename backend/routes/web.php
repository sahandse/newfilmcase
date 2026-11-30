<?php

use App\Http\Controllers\AdminAuthController;
use App\Http\Controllers\AdminController;
use App\Http\Controllers\AuthController;
use App\Http\Middleware\AdminOnly;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => redirect('/site/'));
Route::get('/admin/login', fn () => view('admin.login'))->name('login');
Route::post('/admin/login', [AdminAuthController::class, 'login'])->middleware('throttle:5,1');
Route::middleware(['auth', AdminOnly::class])->prefix('admin')->group(function () {
    Route::get('/', [AdminController::class, 'index'])->name('admin');
    Route::post('/logout', [AdminAuthController::class, 'logout']);
    Route::post('/import', [AdminController::class, 'import'])->middleware('throttle:10,1');
    Route::post('/titles', [AdminController::class, 'createTitle']);
    Route::post('/titles/{id}', [AdminController::class, 'saveTitle']);
    Route::delete('/titles/{id}', [AdminController::class, 'deleteTitle']);
    Route::post('/editorial', [AdminController::class, 'saveEntry']);
    Route::delete('/editorial/{id}', [AdminController::class, 'deleteEntry']);
});
Route::get('/auth/google/start', [AuthController::class, 'googleStart'])->middleware('throttle:20,1');
Route::get('/auth/google/callback', [AuthController::class, 'googleCallback'])->middleware('throttle:20,1');
