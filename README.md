# trading_app

🚀 Getting Started
Prerequisites

Before running the application, make sure you have installed:

Flutter SDK (Stable Channel)
Dart SDK
Android Studio or VS Code
Android Emulator or a physical device

Check your Flutter installation:

bash
flutter doctor

Installation & Run Instructions

Step 1: Clone the repository

bash
git clone https://github.com/YOUR_USERNAME/YOUR_REPOSITORY.git


Step 2: Navigate to the project directory

bash
cd YOUR_REPOSITORY


Step 3: Install dependencies

bash
flutter pub get


Step 4: Connect your device

Start an Android emulator or connect a physical device with USB debugging enabled.

Check available devices:

bash
flutter devices


Step 5: Run the application

bash
flutter run

Run on a Specific Device

For Android:

bash
flutter run -d android


For Chrome (if web support is enabled):

bash
flutter run -d chrome

Run Tests

Execute the test suite:

bash
flutter test

Build APK

To generate a release APK:

bash
flutter build apk --release


The generated APK will be available at:

text
build/app/outputs/flutter-apk/app-release.apk

Additional Notes
No backend setup is required.
Stock prices are generated using a local mock market-data feed.
No API keys or external configuration are required.
Watchlists, wallet balance, holdings, and order history are stored locally.