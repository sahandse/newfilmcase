import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);
  @override
  String toString() => message;
}
class AuthUser {
  final String id,name;
  final String? email,phone;
  final bool isAdmin;
  const AuthUser({required this.id,required this.name,this.email,this.phone,this.isAdmin = false});
  factory AuthUser.fromJson(Map<String,dynamic> json) => AuthUser(id: '${json['id']}',name: '${json['name'] ?? 'کاربر فیلم کیس'}',email: json['email'] as String?,phone: json['phone'] as String?,isAdmin: json['is_admin'] == true);
}
class AuthClient extends ChangeNotifier {
  static const configuredUrl = String.fromEnvironment('AUTH_API_URL');
  String endpoint;
  final http.Client client;
  final FlutterSecureStorage storage;
  AuthClient({String endpoint = configuredUrl,http.Client? client,FlutterSecureStorage? storage}) :
    endpoint = endpoint,client = client ?? http.Client(),storage = storage ?? const FlutterSecureStorage();
  AuthUser? user;
  String? _token;
  Future<void> initializeEndpoint() async {
    final prefs=await SharedPreferences.getInstance();
    if(endpoint.isEmpty) endpoint=prefs.getString('filmcase-api-url') ?? '';
    if(endpoint.isEmpty && kIsWeb && Uri.base.path.startsWith('/site/')) endpoint='${Uri.base.origin}/api/v1/bridge';
  }
  Future<void> setEndpoint(String value) async {
    final uri=Uri.tryParse(value.trim());
    if(uri==null || uri.scheme!='https' || uri.host.isEmpty || uri.hasQuery || uri.hasFragment || uri.userInfo.isNotEmpty || (uri.path.isNotEmpty && uri.path!='/')) throw const AuthFailure('نشانی HTTPS معتبر سرور را وارد کنید.');
    endpoint='${value.trim().replaceFirst(RegExp(r"/+$"),"")}/api/v1/bridge';
    final prefs=await SharedPreferences.getInstance();await prefs.setString('filmcase-api-url',endpoint);
    _token=null;user=null;await storage.delete(key:'filmcase-session');notifyListeners();
  }
  String get apiBase => endpoint.replaceFirst(RegExp(r'/bridge$'),'');
  Map<String,String> get headers => {'Content-Type':'application/json',if(_token!=null)'Authorization':'Bearer $_token'};
  bool get configured => Uri.tryParse(endpoint)?.scheme == 'https';
  Future<Map<String,dynamic>> call(String action,[Map<String,dynamic> data = const {}]) async {
    if(!configured) throw const AuthFailure('سرویس ورود هنوز تنظیم نشده است.');
    final accountActions=['me','logout','device/approve'];
    final target=endpoint.endsWith('/bridge') && accountActions.contains(action) ? endpoint.replaceFirst(RegExp(r'/bridge$'),'/account') : endpoint;
    final uri = Uri.parse(target).replace(queryParameters: {'action':action});
    try {
      final response = await client.post(uri,headers: {'Content-Type':'application/json',if(_token != null) 'Authorization':'Bearer $_token'},
        body: jsonEncode(data)).timeout(const Duration(seconds: 20));
      final json = jsonDecode(response.body) as Map<String,dynamic>;
      if(response.statusCode >= 400) throw AuthFailure('${json['message'] ?? 'درخواست انجام نشد.'}');
      return json;
    } on AuthFailure {rethrow;}
      catch (_) {throw const AuthFailure('ارتباط با سرویس ورود برقرار نشد. دوباره تلاش کنید.');}
  }
  Future<void> restore() async {
    try {
      _token = await storage.read(key: 'filmcase-session');
      if(_token == null) return;
      final response = await call('me');
      user = AuthUser.fromJson(response['user'] as Map<String,dynamic>);
      notifyListeners();
    } catch (_) {_token = null;user = null;}
  }
  Future<void> accept(Map<String,dynamic> response) async {
    _token = response['token'] as String;
    user = AuthUser.fromJson(response['user'] as Map<String,dynamic>);
    try {await storage.write(key: 'filmcase-session',value: _token);} catch (_) {/* Memory session stays usable. */}
    notifyListeners();
  }
  Future<Map<String,dynamic>> requestOtp(String channel,String target) => call('otp/request',{'channel':channel,'target':target});
  Future<void> verifyOtp(String id,String code) async => accept(await call('otp/verify',{'id':id,'code':code}));
  Future<Map<String,dynamic>> startGoogle() => call('google/create');
  Future<Map<String,dynamic>> createDevice() => call('device/create');
  Future<bool> poll(String id,String secret) async {
    final response = await call('flow/poll',{'id':id,'secret':secret});
    if(response['status'] != 'approved') return false;
    await accept(response);return true;
  }
  Future<Map<String,dynamic>> deviceInfo(String code) => call('device/info',{'code':code});
  Future<void> approveDevice(String code) async {await call('device/approve',{'code':code});}
  Future<void> logout() async {
    await call('logout');
    _token = null;user = null;
    try {await storage.delete(key: 'filmcase-session');} finally {notifyListeners();}
  }
  @override
  void dispose() {client.close();super.dispose();}
}
