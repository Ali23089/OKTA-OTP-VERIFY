# SMS Reader App

A Flutter application that reads and displays SMS messages from your Android device.

## Features

- 📱 Read SMS messages from device inbox
- 🔐 Automatic permission handling
- 🔄 Refresh to reload messages
- 📋 View detailed message information
- 🎨 Modern Material Design 3 UI

## Requirements

- Flutter SDK ^3.10.4
- Android device with SMS messages
- SMS read permission

## Installation

1. Clone this repository
2. Run `flutter pub get` to install dependencies
3. Connect your Android device or start an emulator
4. Run `flutter run` to launch the app

## Permissions

The app requires the following Android permissions:
- `READ_SMS` - To read SMS messages
- `RECEIVE_SMS` - To receive SMS messages
- `READ_PHONE_STATE` - To access phone state

These permissions are automatically requested when you first launch the app.

## Usage

1. Launch the app
2. Grant SMS permission when prompted
3. Your SMS messages will be displayed in a list
4. Tap on any message to view full details
5. Use the refresh button to reload messages

## Note

- This app works on Android devices only
- iOS does not allow apps to read SMS messages due to privacy restrictions

## Dependencies

- `sms_reader` - For reading SMS messages
- `permission_handler` - For handling runtime permissions
