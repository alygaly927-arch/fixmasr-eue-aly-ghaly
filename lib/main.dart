import'package:flutter/material.dart';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'firebase_options.dart';

Future<void> main() async {
WidgetsFlutterBinding.ensureInitialized();
await Firebase.initializeApp(
options: DefaultFirebaseOptions.currentPlatform,
);
runApp(const FixMasrApp());
}

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

class FixMasrApp extends StatelessWidget {
const FixMasrApp({super.key});

@override
Widget build(BuildContext context) {
return ValueListenableBuilder<ThemeMode>(
valueListenable: themeNotifier,
builder: (context, mode, _) => MaterialApp(
title: 'FixMasr',
debugShowCheckedModeBanner: false,
themeMode: mode,
darkTheme: ThemeData(
useMaterial3: true,
colorScheme: ColorScheme.fromSeed(
seedColor: Colors.red,
brightness: Brightness.dark,
),
),
theme: ThemeData(
useMaterial3: true,
colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
scaffoldBackgroundColor: Colors.white,
elevatedButtonTheme: ElevatedButtonThemeData(
style: ElevatedButton.styleFrom(
backgroundColor: Colors.red,
foregroundColor: Colors.white,
),
),
),
// Keep the user logged in between app launches.
home: FirebaseAuth.instance.currentUser != null
? const HomeScreen()
: const SplashScreen(),
),
);
}
}

// ---------------- SPLASH SCREEN ----------------

class SplashScreen extends StatelessWidget {
const SplashScreen({super.key});

void _goToLogin(BuildContext context) {
Navigator.push(
context,
MaterialPageRoute(builder: (_) => const LoginScreen()),
);
}

@override
Widget build(BuildContext context) {
return Scaffold(
body: Container(
decoration: const BoxDecoration(
gradient: LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: [Color(0xFFDCEBFF), Color(0xFFF7F4F2)],
),
),
child: SafeArea(
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 32),
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
const Icon(Icons.location_on, size: 90, color: Colors.red),
const SizedBox(height: 16),
const Text(
'FixMasr',
style: TextStyle(
fontSize: 42,
fontWeight: FontWeight.bold,
color: Colors.black87,
),
),
const SizedBox(height: 12),
const Text(
'Report it. Track it.\nImprove your country.',
textAlign: TextAlign.center,
style: TextStyle(fontSize: 16, color: Colors.black54),
),
const SizedBox(height: 32),
const Row(
mainAxisAlignment: MainAxisAlignment.spaceEvenly,
children: [
SplashFeature(icon: Icons.camera_alt_outlined, label: 'Report'),
SplashFeature(icon: Icons.track_changes, label: 'Track'),
SplashFeature(icon: Icons.trending_up, label: 'Improve'),
],
),
const SizedBox(height: 32),
ElevatedButton(
style: ElevatedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
minimumSize: const Size(double.infinity, 0),
),
onPressed: () => _goToLogin(context),
child: const Text('Get Started'),
),
const SizedBox(height: 8),
TextButton(
onPressed: () => _goToLogin(context),
child: const Text(
'Log In',
style: TextStyle(color: Colors.black54),
),
),
],
),
),
),
),
);
}
}

// ---------------- LOGIN SCREEN ----------------

class LoginScreen extends StatefulWidget {
const LoginScreen({super.key});

@override
State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
final TextEditingController _emailController = TextEditingController();
final TextEditingController _passwordController = TextEditingController();
final TextEditingController _nameController = TextEditingController();
final TextEditingController _confirmController = TextEditingController();
bool _obscurePassword = true;
bool _isSignUp = false;
bool _isLoading = false;

@override
void dispose() {
_emailController.dispose();
_passwordController.dispose();
_nameController.dispose();
_confirmController.dispose();
super.dispose();
}

void _showSnack(String message) {
if (!mounted) return;
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text(message)),
);
}

void _goHome() {
if (!mounted) return;
Navigator.pushAndRemoveUntil(
context,
MaterialPageRoute(builder: (_) => const HomeScreen()),
(route) => false,
);
}

Future<void> _handleAuth() async {
final email = _emailController.text.trim();
final password = _passwordController.text.trim();

if (email.isEmpty || password.isEmpty) {
_showSnack('Please fill in all fields');
return;
}
if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
_showSnack('Please enter a valid email address.');
return;
}
if (_isSignUp) {
if (_nameController.text.trim().isEmpty) {
_showSnack('Please enter your name');
return;
}
if (password != _confirmController.text.trim()) {
_showSnack('Passwords do not match');
return;
}
}

setState(() => _isLoading = true);

try {
if (_isSignUp) {
final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
email: email,
password: password,
);
await cred.user?.updateDisplayName(_nameController.text.trim());
} else {
await FirebaseAuth.instance.signInWithEmailAndPassword(
email: email,
password: password,
);
}
_goHome();
} on FirebaseAuthException catch (e) {
String message;
switch (e.code) {
case 'user-not-found':
case 'wrong-password':
case 'invalid-credential':
message = 'Incorrect email or password.';
break;
case 'email-already-in-use':
message = 'An account already exists with this email.';
break;
case 'invalid-email':
message = 'Please enter a valid email address.';
break;
case 'weak-password':
message = 'Password is too weak (min 6 characters).';
break;
case 'network-request-failed':
message = 'No internet connection.';
break;
default:
message = 'Authentication failed: ${e.message}';
}
_showSnack(message);
} catch (e) {
_showSnack('Something went wrong: $e');
} finally {
if (mounted) setState(() => _isLoading = false);
}
}

Future<void> _handleForgotPassword() async {
final email = _emailController.text.trim();
if (email.isEmpty) {
_showSnack('Enter your email first to reset your password.');
return;
}
try {
await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
_showSnack('Password reset email sent! Check your inbox.');
} on FirebaseAuthException catch (e) {
_showSnack('Failed to send reset email: ${e.message}');
}
}

Future<void> _handleGoogleSignIn() async {
try {
final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
if (googleUser == null) return;

final GoogleSignInAuthentication googleAuth =
await googleUser.authentication;

final credential = GoogleAuthProvider.credential(
accessToken: googleAuth.accessToken,
idToken: googleAuth.idToken,
);

await FirebaseAuth.instance.signInWithCredential(credential);
_goHome();
} catch (e) {
_showSnack('Google sign-in failed: $e');
}
}

Future<void> _handleAppleSignIn() async {
try {
final appleCredential = await SignInWithApple.getAppleIDCredential(
scopes: [
AppleIDAuthorizationScopes.email,
AppleIDAuthorizationScopes.fullName,
],
);

final oAuthProvider = OAuthProvider('apple.com');
final credential = oAuthProvider.credential(
idToken: appleCredential.identityToken,
accessToken: appleCredential.authorizationCode,
);

await FirebaseAuth.instance.signInWithCredential(credential);
_goHome();
} catch (e) {
_showSnack('Apple sign-in failed: $e');
}
}

@override
Widget build(BuildContext context) {
return Scaffold(
body: SafeArea(
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 24),
child: SingleChildScrollView(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const SizedBox(height: 40),
Text(
_isSignUp ? 'Create Account' : 'Welcome Back!',
style: const TextStyle(
fontSize: 28,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 24),
if (_isSignUp) ...[
TextField(
controller: _nameController,
textCapitalization: TextCapitalization.words,
decoration: InputDecoration(
labelText: 'Full name',
prefixIcon: const Icon(Icons.person_outline),
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(10),
),
),
),
const SizedBox(height: 16),
],
TextField(
controller: _emailController,
keyboardType: TextInputType.emailAddress,
decoration: InputDecoration(
labelText: 'Email',
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(10),
),
),
),
const SizedBox(height: 16),
TextField(
controller: _passwordController,
obscureText: _obscurePassword,
decoration: InputDecoration(
labelText: 'Password',
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(10),
),
suffixIcon: IconButton(
icon: Icon(
_obscurePassword
? Icons.visibility_off
: Icons.visibility,
),
onPressed: () {
setState(() => _obscurePassword = !_obscurePassword);
},
),
),
),
if (_isSignUp) ...[
const SizedBox(height: 16),
TextField(
controller: _confirmController,
obscureText: _obscurePassword,
decoration: InputDecoration(
labelText: 'Confirm password',
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(10),
),
),
),
],
if (!_isSignUp)
Align(
alignment: Alignment.centerRight,
child: TextButton(
onPressed: _handleForgotPassword,
child: const Text('Forgot Password?'),
),
),
const SizedBox(height: 8),
ElevatedButton(
style: ElevatedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
minimumSize: const Size(double.infinity, 0),
),
onPressed: _isLoading ? null : _handleAuth,
child: _isLoading
? const SizedBox(
height: 20,
width: 20,
child: CircularProgressIndicator(
strokeWidth: 2,
color: Colors.white,
),
)
: Text(_isSignUp ? 'Sign Up' : 'Log In'),
),
const SizedBox(height: 8),
Center(
child: TextButton(
onPressed: () {
setState(() => _isSignUp = !_isSignUp);
},
child: Text(
_isSignUp
? 'Already have an account? Log In'
: "Don't have an account? Sign Up",
),
),
),
const SizedBox(height: 16),
const Row(
children: [
Expanded(child: Divider()),
Padding(
padding: EdgeInsets.symmetric(horizontal: 8),
child: Text(
'or continue with',
style: TextStyle(color: Colors.black54),
),
),
Expanded(child: Divider()),
],
),
const SizedBox(height: 16),
OutlinedButton.icon(
onPressed: _handleGoogleSignIn,
icon: const Icon(Icons.g_mobiledata, size: 28),
label: const Text('Continue with Google'),
style: OutlinedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
minimumSize: const Size(double.infinity, 0),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
),
),
const SizedBox(height: 12),
OutlinedButton.icon(
onPressed: _handleAppleSignIn,
icon: const Icon(Icons.apple),
label: const Text('Continue with Apple'),
style: OutlinedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
minimumSize: const Size(double.infinity, 0),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
),
),
const SizedBox(height: 24),
],
),
),
),
),
);
}
}

// ---------------- HOME SCREEN ----------------

class HomeScreen extends StatefulWidget {
const HomeScreen({super.key});

@override
State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
int _selectedIndex = 0;

String get _userName {
final user = FirebaseAuth.instance.currentUser;
final displayName = user?.displayName;
if (displayName != null && displayName.isNotEmpty) return displayName;
final email = user?.email;
if (email != null && email.contains('@')) return email.split('@').first;
return 'there';
}

Widget _buildBody() {
switch (_selectedIndex) {
case 0:
return _buildHomeTab();
case 1:
return const ReportsTab();
case 2:
return _buildProfileTab();
default:
return _buildHomeTab();
}
}

Future<void> _logout() async {
final ok = await showDialog<bool>(
context: context,
builder: (c) => AlertDialog(
title: const Text('Log out?'),
content: const Text('You will need to sign in again.'),
actions: [
TextButton(
onPressed: () => Navigator.pop(c, false),
child: const Text('Cancel'),
),
TextButton(
onPressed: () => Navigator.pop(c, true),
child: const Text('Log Out'),
),
],
),
);
if (ok != true) return;
try {
await GoogleSignIn().signOut();
} catch (_) {}
await FirebaseAuth.instance.signOut();
if (!mounted) return;
Navigator.pushAndRemoveUntil(
context,
MaterialPageRoute(builder: (_) => const SplashScreen()),
(route) => false,
);
}

Future<void> _editName() async {
final controller = TextEditingController(
text: FirebaseAuth.instance.currentUser?.displayName ?? '',
);
final name = await showDialog<String>(
context: context,
builder: (c) => AlertDialog(
title: const Text('Edit name'),
content: TextField(
controller: controller,
autofocus: true,
decoration: const InputDecoration(labelText: 'Your name'),
),
actions: [
TextButton(
onPressed: () => Navigator.pop(c),
child: const Text('Cancel'),
),
TextButton(
onPressed: () => Navigator.pop(c, controller.text.trim()),
child: const Text('Save'),
),
],
),
);
if (name == null || name.isEmpty) return;
await FirebaseAuth.instance.currentUser?.updateDisplayName(name);
await FirebaseAuth.instance.currentUser?.reload();
if (mounted) setState(() {});
}

Widget _buildProfileTab() {
final user = FirebaseAuth.instance.currentUser;
return SafeArea(
child: SingleChildScrollView(
padding: const EdgeInsets.all(20),
child: Column(
children: [
CircleAvatar(
radius: 40,
backgroundColor: Colors.red,
child: Text(
_userName[0].toUpperCase(),
style: const TextStyle(fontSize: 32, color: Colors.white),
),
),
const SizedBox(height: 12),
Text(
_userName,
style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
),
Text(user?.email ?? '', style: const TextStyle(color: Colors.black54)),
const SizedBox(height: 20),
StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
stream: userReportsStream(),
builder: (context, snap) => ReportStatsRow(
reports: snap.hasData
? snap.data!.docs.map((d) => d.data()).toList()
: <Map<String, dynamic>>[],
),
),
const SizedBox(height: 12),
ListTile(
leading: const Icon(Icons.edit_outlined, color: Colors.red),
title: const Text('Edit Name'),
trailing: const Icon(Icons.chevron_right),
onTap: _editName,
),
ListTile(
leading: const Icon(Icons.list_alt_outlined, color: Colors.red),
title: const Text('My Reports'),
trailing: const Icon(Icons.chevron_right),
onTap: () => setState(() => _selectedIndex = 1),
),
ListTile(
leading: const Icon(Icons.lock_reset, color: Colors.red),
title: const Text('Reset Password'),
trailing: const Icon(Icons.chevron_right),
onTap: () async {
final email = user?.email;
if (email == null) return;
await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
if (!mounted) return;
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(content: Text('Password reset email sent')),
);
},
),
SwitchListTile(
secondary: const Icon(Icons.dark_mode_outlined, color: Colors.red),
title: const Text('Dark Mode'),
value: themeNotifier.value == ThemeMode.dark,
onChanged: (v) {
themeNotifier.value = v ? ThemeMode.dark : ThemeMode.light;
setState(() {});
},
),
ListTile(
leading: const Icon(Icons.info_outline, color: Colors.red),
title: const Text('About FixMasr'),
trailing: const Icon(Icons.chevron_right),
onTap: () => showAboutDialog(
context: context,
applicationName: 'FixMasr',
applicationVersion: '1.0.0',
applicationLegalese: 'Report it. Track it. Improve your country.',
),
),
const SizedBox(height: 12),
OutlinedButton.icon(
icon: const Icon(Icons.logout, color: Colors.red),
label: const Text('Log Out'),
style: OutlinedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
minimumSize: const Size(double.infinity, 0),
side: const BorderSide(color: Colors.red),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
),
onPressed: _logout,
),
],
),
),
);
}

Widget _buildHomeTab() {
return SafeArea(
child: SingleChildScrollView(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
CircleAvatar(
backgroundColor: Colors.red,
child: Text(
_userName[0].toUpperCase(),
style: const TextStyle(color: Colors.white),
),
),
const SizedBox(width: 12),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Welcome back,',
style: TextStyle(color: Colors.black54),
),
Text(
_userName,
style: const TextStyle(
fontSize: 22,
fontWeight: FontWeight.bold,
),
),
],
),
),
],
),
const SizedBox(height: 20),
ElevatedButton.icon(
icon: const Icon(Icons.add_a_photo_outlined),
label: const Text('Report an Issue'),
style: ElevatedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
minimumSize: const Size(double.infinity, 0),
),
onPressed: () {
Navigator.push(
context,
MaterialPageRoute(builder: (_) => const ReportIssueScreen()),
);
},
),
const SizedBox(height: 12),
OutlinedButton.icon(
icon: const Icon(Icons.list_alt_outlined, color: Colors.red),
label: const Text('View My Reports'),
style: OutlinedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
minimumSize: const Size(double.infinity, 0),
side: const BorderSide(color: Colors.red),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
),
onPressed: () => setState(() => _selectedIndex = 1),
),
const SizedBox(height: 24),
const Text(
'Popular Categories',
style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
const SizedBox(height: 12),
GridView.count(
shrinkWrap: true,
physics: const NeverScrollableScrollPhysics(),
crossAxisCount: 3,
mainAxisSpacing: 12,
crossAxisSpacing: 12,
children: const [
CategoryCard(icon: Icons.edit_road, label: 'Roads'),
CategoryCard(icon: Icons.lightbulb_outline, label: 'Lighting'),
CategoryCard(icon: Icons.water_drop_outlined, label: 'Water'),
CategoryCard(icon: Icons.delete_outline, label: 'Garbage'),
CategoryCard(icon: Icons.bolt, label: 'Electricity'),
],
),
const SizedBox(height: 24),
const HomeReportsSection(),
],
),
),
);
}

@override
Widget build(BuildContext context) {
return Scaffold(
body: _buildBody(),
bottomNavigationBar: BottomNavigationBar(
currentIndex: _selectedIndex,
selectedItemColor: Colors.red,
unselectedItemColor: Colors.black54,
onTap: (index) {
setState(() => _selectedIndex = index);
},
items: const [
BottomNavigationBarItem(
icon: Icon(Icons.home_outlined),
label: 'Home',
),
BottomNavigationBarItem(
icon: Icon(Icons.list_alt_outlined),
label: 'Reports',
),
BottomNavigationBarItem(
icon: Icon(Icons.person_outline),
label: 'Profile',
),
],
),
);
}
}

// ---------------- CATEGORY CARD ----------------

class CategoryCard extends StatelessWidget {
final IconData icon;
final String label;

const CategoryCard({super.key, required this.icon, required this.label});

@override
Widget build(BuildContext context) {
return Card(
elevation: 2,
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(12),
),
child: InkWell(
borderRadius: BorderRadius.circular(12),
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => ReportIssueScreen(initialCategory: label),
),
);
},
child: Padding(
padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Icon(icon, size: 32, color: Colors.red),
const SizedBox(height: 8),
Text(
label,
style: const TextStyle(fontWeight: FontWeight.w500),
),
],
),
),
),
);
}
}

// ---------------- REPORT ISSUE SCREEN ----------------

class ReportIssueScreen extends StatefulWidget {
final String? initialCategory;

const ReportIssueScreen({super.key, this.initialCategory});

@override
State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
final _formKey = GlobalKey<FormState>();
final TextEditingController _descriptionController = TextEditingController();
final ImagePicker _picker = ImagePicker();

String? _selectedCategory;
String _priority = 'Medium';
bool _anonymous = false;
final TextEditingController _landmarkController = TextEditingController();
File? _selectedImage;
Position? _currentPosition;
bool _isFetchingLocation = false;
bool _isSubmitting = false;

final List<String> _categories = [
'Roads',
'Lighting',
'Water',
'Garbage',
'Electricity',
];

@override
void initState() {
super.initState();
_selectedCategory = widget.initialCategory;
}

@override
void dispose() {
_descriptionController.dispose();
_landmarkController.dispose();
super.dispose();
}

void _showSnack(String message) {
if (!mounted) return;
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text(message)),
);
}

Future<void> _pickImage(ImageSource source) async {
try {
final pickedFile = await _picker.pickImage(
source: source,
imageQuality: 70,
maxWidth: 1080,
);
if (pickedFile != null && mounted) {
setState(() {
_selectedImage = File(pickedFile.path);
});
}
} catch (e) {
_showSnack('Failed to pick image: $e');
}
}

void _showImageSourceDialog() {
showModalBottomSheet(
context: context,
builder: (sheetContext) {
return SafeArea(
child: Wrap(
children: [
ListTile(
leading: const Icon(Icons.camera_alt, color: Colors.red),
title: const Text('Take a Photo'),
onTap: () {
Navigator.pop(sheetContext);
_pickImage(ImageSource.camera);
},
),
ListTile(
leading: const Icon(Icons.photo_library, color: Colors.red),
title: const Text('Choose from Gallery'),
onTap: () {
Navigator.pop(sheetContext);
_pickImage(ImageSource.gallery);
},
),
],
),
);
},
);
}

Future<void> _getCurrentLocation() async {
setState(() => _isFetchingLocation = true);
try {
final serviceEnabled = await Geolocator.isLocationServiceEnabled();
if (!serviceEnabled) {
_showSnack('Please enable location services 📍');
return;
}

LocationPermission permission = await Geolocator.checkPermission();
if (permission == LocationPermission.denied) {
permission = await Geolocator.requestPermission();
if (permission == LocationPermission.denied) {
_showSnack('Location permission denied');
return;
}
}

if (permission == LocationPermission.deniedForever) {
_showSnack(
'Location permission permanently denied. Enable it in Settings.',
);
return;
}

final position = await Geolocator.getCurrentPosition(
locationSettings: const LocationSettings(
accuracy: LocationAccuracy.high,
),
);

if (!mounted) return;
setState(() => _currentPosition = position);
_showSnack('Location attached ✅');
} catch (e) {
_showSnack('Failed to get location: $e');
} finally {
if (mounted) setState(() => _isFetchingLocation = false);
}
}

Future<void> _submitReport() async {
if (!_formKey.currentState!.validate()) return;

if (_selectedImage == null) {
_showSnack('Please add a photo of the issue 📷');
return;
}

final user = FirebaseAuth.instance.currentUser;
if (user == null) {
_showSnack('You must be logged in to submit a report.');
return;
}

setState(() => _isSubmitting = true);

try {
final timestamp = DateTime.now().millisecondsSinceEpoch;
final storageRef = FirebaseStorage.instance
.ref()
.child('report_images/${user.uid}_$timestamp.jpg');

await storageRef.putFile(_selectedImage!);
final imageUrl = await storageRef.getDownloadURL();

await FirebaseFirestore.instance.collection('reports').add({
'userId': user.uid,
'category': _selectedCategory,
'description': _descriptionController.text.trim(),
'imageUrl': imageUrl,
'latitude': _currentPosition?.latitude,
'longitude': _currentPosition?.longitude,
'status': 'Pending',
'priority': _priority,
'landmark': _landmarkController.text.trim(),
'anonymous': _anonymous,
'userName': _anonymous ? null : user.displayName,
'createdAt': FieldValue.serverTimestamp(),
});

if (!mounted) return;
await showDialog(
context: context,
builder: (c) => AlertDialog(
title: const Text('Report submitted ✅'),
content: const Text(
'Thank you! You can track its status in the Reports tab.',
),
actions: [
TextButton(
onPressed: () => Navigator.pop(c),
child: const Text('OK'),
),
],
),
);
if (mounted) Navigator.pop(context);
} catch (e) {
_showSnack('Failed to submit report: $e');
} finally {
if (mounted) setState(() => _isSubmitting = false);
}
}

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(title: const Text('Report an Issue')),
body: SafeArea(
child: Padding(
padding: const EdgeInsets.all(20),
child: Form(
key: _formKey,
child: SingleChildScrollView(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
GestureDetector(
onTap: _showImageSourceDialog,
child: Stack(
children: [
Container(
height: 180,
width: double.infinity,
decoration: BoxDecoration(
color: Colors.grey.shade200,
borderRadius: BorderRadius.circular(12),
image: _selectedImage != null
? DecorationImage(
image: FileImage(_selectedImage!),
fit: BoxFit.cover,
)
: null,
),
child: _selectedImage == null
? const Center(
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(
Icons.camera_alt_outlined,
size: 40,
color: Colors.grey,
),
SizedBox(height: 8),
Text(
'Tap to add a photo',
style: TextStyle(color: Colors.grey),
),
],
),
)
: null,
),
if (_selectedImage != null)
Positioned(
top: 8,
right: 8,
child: CircleAvatar(
backgroundColor: Colors.black54,
radius: 14,
child: IconButton(
padding: EdgeInsets.zero,
icon: const Icon(
Icons.close,
size: 18,
color: Colors.white,
),
onPressed: () {
setState(() => _selectedImage = null);
},
),
),
),
],
),
),
const SizedBox(height: 20),
DropdownButtonFormField<String>(
initialValue: _selectedCategory,
decoration: InputDecoration(
labelText: 'Category',
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(10),
),
),
items: _categories.map((category) {
return DropdownMenuItem(
value: category,
child: Text(category),
);
}).toList(),
onChanged: (value) {
setState(() => _selectedCategory = value);
},
validator: (value) {
if (value == null || value.isEmpty) {
return 'Please select a category';
}
return null;
},
),
const SizedBox(height: 16),
TextFormField(
controller: _descriptionController,
maxLines: 4,
maxLength: 300,
decoration: InputDecoration(
labelText: 'Description',
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(10),
),
),
validator: (value) {
if (value == null || value.trim().isEmpty) {
return 'Please describe the issue';
}
return null;
},
),
const SizedBox(height: 16),
const Text(
'Priority',
style: TextStyle(fontWeight: FontWeight.w600),
),
const SizedBox(height: 8),
Wrap(
spacing: 8,
children: ['Low', 'Medium', 'High'].map((p) {
return ChoiceChip(
label: Text(p),
selected: _priority == p,
onSelected: (_) => setState(() => _priority = p),
);
}).toList(),
),
const SizedBox(height: 16),
TextFormField(
controller: _landmarkController,
decoration: InputDecoration(
labelText: 'Landmark / address (optional)',
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(10),
),
),
),
SwitchListTile(
contentPadding: EdgeInsets.zero,
title: const Text('Report anonymously'),
value: _anonymous,
onChanged: (v) => setState(() => _anonymous = v),
),
const SizedBox(height: 8),
OutlinedButton.icon(
onPressed: _isFetchingLocation ? null : _getCurrentLocation,
icon: _isFetchingLocation
? const SizedBox(
height: 16,
width: 16,
child: CircularProgressIndicator(strokeWidth: 2),
)
: const Icon(Icons.location_on, color: Colors.red),
label: Text(
_currentPosition == null
? 'Attach Current Location'
: 'Location Attached (${_currentPosition!.latitude.toStringAsFixed(3)}, ${_currentPosition!.longitude.toStringAsFixed(3)})',
),
style: OutlinedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
side: const BorderSide(color: Colors.red),
),
),
const SizedBox(height: 24),
ElevatedButton(
onPressed: _isSubmitting ? null : _submitReport,
style: ElevatedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
minimumSize: const Size(double.infinity, 0),
),
child: _isSubmitting
? const SizedBox(
height: 20,
width: 20,
child: CircularProgressIndicator(
strokeWidth: 2,
color: Colors.white,
),
)
: const Text('Submit Report'),
),
],
),
),
),
),
),
);
}
}


// ---------------- SHARED HELPERS ----------------

Stream<QuerySnapshot<Map<String, dynamic>>> userReportsStream() {
return FirebaseFirestore.instance
.collection('reports')
.where('userId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
.snapshots();
}

List<QueryDocumentSnapshot<Map<String, dynamic>>> sortedReports(
QuerySnapshot<Map<String, dynamic>> snap,
) {
final docs = snap.docs.toList();
docs.sort((a, b) {
final ta = a.data()['createdAt'] as Timestamp?;
final tb = b.data()['createdAt'] as Timestamp?;
return (tb?.millisecondsSinceEpoch ?? 0)
.compareTo(ta?.millisecondsSinceEpoch ?? 0);
});
return docs;
}

class SplashFeature extends StatelessWidget {
final IconData icon;
final String label;

const SplashFeature({super.key, required this.icon, required this.label});

@override
Widget build(BuildContext context) {
return Column(
children: [
Icon(icon, color: Colors.red, size: 28),
const SizedBox(height: 6),
Text(label, style: const TextStyle(color: Colors.black54, fontSize: 13)),
],
);
}
}

class StatBox extends StatelessWidget {
final String label;
final int value;
final Color color;

const StatBox({
super.key,
required this.label,
required this.value,
required this.color,
});

@override
Widget build(BuildContext context) {
return Expanded(
child: Card(
elevation: 2,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
child: Padding(
padding: const EdgeInsets.symmetric(vertical: 12),
child: Column(
children: [
Text(
'$value',
style: TextStyle(
fontSize: 22,
fontWeight: FontWeight.bold,
color: color,
),
),
Text(label, style: const TextStyle(fontSize: 11)),
],
),
),
),
);
}
}

class ReportStatsRow extends StatelessWidget {
final List<Map<String, dynamic>> reports;

const ReportStatsRow({super.key, required this.reports});

int _count(String status) =>
reports.where((r) => (r['status'] ?? 'Pending') == status).length;

@override
Widget build(BuildContext context) {
return Row(
children: [
StatBox(label: 'Total', value: reports.length, color: Colors.red),
StatBox(label: 'Pending', value: _count('Pending'), color: Colors.orange),
StatBox(label: 'In Progress', value: _count('In Progress'), color: Colors.blue),
StatBox(label: 'Fixed', value: _count('Fixed'), color: Colors.green),
],
);
}
}

class HomeReportsSection extends StatelessWidget {
const HomeReportsSection({super.key});

@override
Widget build(BuildContext context) {
return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
stream: userReportsStream(),
builder: (context, snap) {
if (snap.hasError) {
return Text('Could not load reports: ${snap.error}');
}
if (!snap.hasData) {
return const Center(child: CircularProgressIndicator());
}
final docs = sortedReports(snap.data!);
return Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Your Activity',
style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
const SizedBox(height: 12),
ReportStatsRow(reports: docs.map((d) => d.data()).toList()),
const SizedBox(height: 24),
const Text(
'Recent Reports',
style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
const SizedBox(height: 12),
if (docs.isEmpty)
const Text(
'No reports yet. Report your first issue above!',
style: TextStyle(color: Colors.black54),
),
for (final d in docs.take(3))
Padding(
padding: const EdgeInsets.only(bottom: 12),
child: ReportCard(docId: d.id, data: d.data()),
),
],
);
},
);
}
}

// ---------------- REPORTS TAB ----------------

class ReportsTab extends StatefulWidget {
const ReportsTab({super.key});

@override
State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
static const _filters = ['All', 'Pending', 'In Progress', 'Fixed'];
String _filter = 'All';
String _query = '';

@override
Widget build(BuildContext context) {
return SafeArea(
child: Padding(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'My Reports',
style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
),
const SizedBox(height: 12),
TextField(
onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
decoration: InputDecoration(
hintText: 'Search reports',
prefixIcon: const Icon(Icons.search),
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(10),
),
),
),
const SizedBox(height: 12),
SizedBox(
height: 40,
child: ListView(
scrollDirection: Axis.horizontal,
children: _filters.map((f) {
return Padding(
padding: const EdgeInsets.only(right: 8),
child: ChoiceChip(
label: Text(f),
selected: _filter == f,
onSelected: (_) => setState(() => _filter = f),
),
);
}).toList(),
),
),
const SizedBox(height: 12),
Expanded(
child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
stream: userReportsStream(),
builder: (context, snapshot) {
if (snapshot.hasError) {
return Center(
child: Text('Could not load reports: ${snapshot.error}'),
);
}
if (!snapshot.hasData) {
return const Center(child: CircularProgressIndicator());
}
final docs = sortedReports(snapshot.data!).where((d) {
final data = d.data();
if (_filter != 'All' &&
(data['status'] ?? 'Pending') != _filter) {
return false;
}
if (_query.isEmpty) return true;
final text =
'${data['category']} ${data['description']} ${data['landmark']}'
.toLowerCase();
return text.contains(_query);
}).toList();
if (docs.isEmpty) {
return const Center(
child: Text(
'No reports found.',
textAlign: TextAlign.center,
),
);
}
return ListView.separated(
itemCount: docs.length,
separatorBuilder: (_, __) => const SizedBox(height: 12),
itemBuilder: (context, i) =>
ReportCard(docId: docs[i].id, data: docs[i].data()),
);
},
),
),
],
),
),
);
}
}

class ReportCard extends StatelessWidget {
final String docId;
final Map<String, dynamic> data;

const ReportCard({super.key, required this.docId, required this.data});

@override
Widget build(BuildContext context) {
final imageUrl = data['imageUrl'] as String?;
return Card(
elevation: 2,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
child: ListTile(
contentPadding: const EdgeInsets.all(12),
leading: ClipRRect(
borderRadius: BorderRadius.circular(8),
child: imageUrl == null
? const SizedBox(width: 56, height: 56, child: Icon(Icons.image))
: Image.network(
imageUrl,
width: 56,
height: 56,
fit: BoxFit.cover,
errorBuilder: (_, __, ___) => const SizedBox(
width: 56,
height: 56,
child: Icon(Icons.image_not_supported),
),
),
),
title: Text(
data['category'] as String? ?? 'Issue',
style: const TextStyle(fontWeight: FontWeight.w600),
),
subtitle: Text(
'${data['priority'] ?? 'Medium'} priority · ${data['description'] ?? ''}',
maxLines: 1,
overflow: TextOverflow.ellipsis,
),
trailing: StatusChip(status: data['status'] as String? ?? 'Pending'),
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => ReportDetailScreen(docId: docId, data: data),
),
);
},
),
);
}
}

class StatusChip extends StatelessWidget {
final String status;

const StatusChip({super.key, required this.status});

@override
Widget build(BuildContext context) {
final (Color bg, Color fg) = switch (status) {
'Fixed' => (const Color(0xFFE8F5E9), const Color(0xFF1B5E20)),
'In Progress' => (const Color(0xFFE3F2FD), const Color(0xFF0D47A1)),
_ => (const Color(0xFFFFF3E0), const Color(0xFF8A4B00)),
};
return Container(
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
decoration: BoxDecoration(
color: bg,
borderRadius: BorderRadius.circular(20),
),
child: Text(
status,
style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
),
);
}
}

class StatusTimeline extends StatelessWidget {
final String status;

const StatusTimeline({super.key, required this.status});

static const _steps = ['Pending', 'In Progress', 'Fixed'];

@override
Widget build(BuildContext context) {
var current = _steps.indexOf(status);
if (current < 0) current = 0;
return Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
for (var i = 0; i < _steps.length; i++) ...[
if (i > 0)
Expanded(
child: Padding(
padding: const EdgeInsets.only(top: 11),
child: Divider(
height: 2,
thickness: 2,
color: i <= current ? Colors.red : Colors.grey.shade300,
),
),
),
Column(
children: [
CircleAvatar(
radius: 12,
backgroundColor: i <= current ? Colors.red : Colors.grey.shade300,
child: Icon(
i <= current ? Icons.check : Icons.circle,
size: 14,
color: Colors.white,
),
),
const SizedBox(height: 4),
Text(_steps[i], style: const TextStyle(fontSize: 11)),
],
),
],
],
);
}
}

// ---------------- REPORT DETAIL SCREEN ----------------

class ReportDetailScreen extends StatelessWidget {
final String docId;
final Map<String, dynamic> data;

const ReportDetailScreen({super.key, required this.docId, required this.data});

Future<void> _delete(BuildContext context) async {
final ok = await showDialog<bool>(
context: context,
builder: (c) => AlertDialog(
title: const Text('Delete this report?'),
content: const Text('This cannot be undone.'),
actions: [
TextButton(
onPressed: () => Navigator.pop(c, false),
child: const Text('Cancel'),
),
TextButton(
onPressed: () => Navigator.pop(c, true),
child: const Text('Delete'),
),
],
),
);
if (ok != true) return;
try {
final url = data['imageUrl'] as String?;
if (url != null) {
try {
await FirebaseStorage.instance.refFromURL(url).delete();
} catch (_) {}
}
await FirebaseFirestore.instance.collection('reports').doc(docId).delete();
if (context.mounted) Navigator.pop(context);
} catch (e) {
if (context.mounted) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Failed to delete: $e')),
);
}
}
}

@override
Widget build(BuildContext context) {
final imageUrl = data['imageUrl'] as String?;
final lat = data['latitude'];
final lng = data['longitude'];
final landmark = (data['landmark'] as String?) ?? '';
final status = data['status'] as String? ?? 'Pending';
final createdAt = data['createdAt'];
final date = createdAt is Timestamp
? createdAt.toDate().toString().substring(0, 16)
: '';

return Scaffold(
appBar: AppBar(title: const Text('Report Details')),
body: ListView(
padding: const EdgeInsets.all(20),
children: [
GestureDetector(
onTap: imageUrl == null
? null
: () => showDialog(
context: context,
builder: (_) => Dialog(
child: InteractiveViewer(child: Image.network(imageUrl)),
),
),
child: ClipRRect(
borderRadius: BorderRadius.circular(12),
child: imageUrl == null
? Container(height: 220, color: Colors.grey.shade200)
: Image.network(
imageUrl,
height: 220,
fit: BoxFit.cover,
errorBuilder: (_, __, ___) => Container(
height: 220,
color: Colors.grey.shade200,
child: const Icon(Icons.image_not_supported),
),
),
),
),
const SizedBox(height: 16),
Row(
children: [
Text(
data['category'] as String? ?? 'Issue',
style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
),
const Spacer(),
StatusChip(status: status),
],
),
const SizedBox(height: 8),
Wrap(
spacing: 8,
children: [
Chip(label: Text('${data['priority'] ?? 'Medium'} priority')),
if (data['anonymous'] == true)
const Chip(label: Text('Anonymous')),
],
),
const SizedBox(height: 16),
StatusTimeline(status: status),
const SizedBox(height: 20),
const Text('Description', style: TextStyle(fontWeight: FontWeight.w600)),
const SizedBox(height: 4),
Text(data['description'] as String? ?? ''),
const SizedBox(height: 12),
if (landmark.isNotEmpty)
ListTile(
contentPadding: EdgeInsets.zero,
leading: const Icon(Icons.place_outlined, color: Colors.red),
title: Text(landmark),
),
if (lat is num && lng is num)
ListTile(
contentPadding: EdgeInsets.zero,
leading: const Icon(Icons.location_on, color: Colors.red),
title: Text('${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}'),
trailing: IconButton(
icon: const Icon(Icons.copy),
tooltip: 'Copy coordinates',
onPressed: () {
Clipboard.setData(ClipboardData(text: '$lat, $lng'));
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(content: Text('Coordinates copied')),
);
},
),
),
if (date.isNotEmpty)
ListTile(
contentPadding: EdgeInsets.zero,
leading: const Icon(Icons.schedule, color: Colors.red),
title: Text('Reported on $date'),
),
if (status == 'Pending') ...[
const SizedBox(height: 16),
OutlinedButton.icon(
icon: const Icon(Icons.delete_outline, color: Colors.red),
label: const Text('Delete Report'),
style: OutlinedButton.styleFrom(
padding: const EdgeInsets.symmetric(vertical: 14),
side: const BorderSide(color: Colors.red),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
),
onPressed: () => _delete(context),
),
],
],
),
);
}
}
