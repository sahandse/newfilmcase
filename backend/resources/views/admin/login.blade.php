@extends('admin.layout')
@section('title','ورود مدیر | فیلم کیس')
@section('content')<section class="login panel"><span class="eyebrow">خوش آمدید</span><h1>اتاق فرمان فیلم کیس</h1><p class="muted">برای مدیریت کاتالوگ و تحریریه وارد شوید.</p><form method="post" action="/admin/login">@csrf<label>ایمیل مدیر<input name="email" type="email" required autocomplete="username" dir="ltr" value="{{old('email')}}"></label><label>رمز عبور<input name="password" type="password" required autocomplete="current-password" dir="ltr"></label><button>ورود امن</button></form></section>@endsection
