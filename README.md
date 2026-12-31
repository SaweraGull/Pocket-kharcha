<div align="center">

<img src="assets/logo.png" width="120" alt="Pocket Kharcha Logo" />

# Pocket Kharcha

### Track every rupee.

A student expense tracker app built with Flutter — manage your pocket money, set a monthly budget, and see exactly where your money goes. Works fully offline, no internet needed.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-Null%20Safety-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)](https://www.android.com)
[![Database](https://img.shields.io/badge/Database-SQLite-003B57?logo=sqlite&logoColor=white)](https://www.sqlite.org)

**[📱 Download the APK](../../releases/latest)**

</div>

---

## About

Pocket Kharcha is a personal finance app designed for students. Most students receive a fixed amount of pocket money every month but have no idea where it disappears. This app solves that problem: record every income and expense in seconds, set a monthly budget, and get a clear visual breakdown of your spending by category.

The app supports multiple user accounts on the same device — each account has its own separate data, protected by a password. Everything is stored locally on the phone using SQLite, so the app works completely offline and your data never leaves your device.it's the very clean and responsive with clean ui.Its the stratup to spourt our coding journey .

## Features

### 💰 Expense Tracking
- Add income and expense entries with title, amount, category and date
- Categories: Food, Transport, Education, Mobile, Shopping and Other
- Edit any transaction by tapping it, delete with a swipe
- Dashboard with total balance, this month's income and expense, and recent transactions

### 📊 Monthly Budget
- Set your monthly budget and watch your spending against it
- Progress bar turns orange at 80% and red when you cross the limit
- Remaining amount always visible on the home screen

### 📈 Statistics
- Donut chart showing where your money went this month
- Category-wise totals with percentages and progress bars
- Share your monthly summary as text with one tap

### 🔍 Search & Filters
- Search transactions by title
- Filter by type (Income / Expense) and by category
- Transactions grouped by date for easy reading

### 👤 User Accounts
- Register and log in with email and password
add user account 
- Passwords are hashed with SHA-256 — never stored in plain text
- Forgot password recovery through a security question
- Edit profile, change password, or delete your account anytime
- Each account's data is completely separate from other accounts

### 🎨 Design
- Dark theme with neon green accents
- Material 3 design with the Poppins font
- Custom splash screen and app icon
- Amounts formatted in Pakistani Rupees (Rs 1,250)

## Tech Stack

| Technology | Purpose |
|---|---|
| **Flutter** | Cross-platform UI framework |
| **Dart** | Programming language (null safety) |
| **sqflite** | Local SQLite database for users and transactions |
| **shared_preferences** | Saving the login session |
| **fl_chart** | Donut chart on the Stats screen |
| **crypto** | SHA-256 password hashing |
| **intl** | Currency and date formatting |
| **google_fonts** | Poppins font |
| **share_plus** | Sharing the monthly summary |

State management is kept simple and clean with `setState` and `FutureBuilder` — no heavy state management libraries.

## Database Design

The app uses a local SQLite database with two tables:

**users** — `id`, `name`, `email` (unique), `password_hash`, `monthly_budget`, `security_question`, `security_answer_hash`, `created_at`

**transactions** — `id`, `user_id` (owner of the transaction), `title`, `amount`, `category`, `type` (income/expense), `date`

Every transaction belongs to a user, and all queries are filtered by the logged-in user's id, so accounts never see each other's data.

## Project Structure

```
lib/
├── main.dart                  # App entry point + session check
├── theme/
│   └── app_theme.dart         # Dark + neon green theme
├── models/
│   ├── transaction_model.dart
│   └── user_model.dart
├── db/
│   └── database_helper.dart   # SQLite setup, migrations, queries
├── data/
│   └── categories.dart        # Expense categories with icons
├── screens/
│   ├── splash_screen.dart
│   ├── login_screen.dart
│   ├── register_screen.dart
│   ├── home_screen.dart
│   ├── add_edit_screen.dart
│   ├── all_transactions_screen.dart
│   ├── stats_screen.dart
│   └── profile_screen.dart
└── widgets/
    ├── balance_card.dart
    └── transaction_tile.dart
```

## Getting Started

### Download the app
Grab the latest APK from the **[Releases](../../releases/latest)** page and install it on your Android phone.

### Run from source

Make sure [Flutter](https://docs.flutter.dev/get-started/install) is installed, then:

```bash
# Clone the repository
git clone https://github.com/daniyalrajput599/pocket-kharcha.git
cd pocket-kharcha

# Install dependencies
flutter pub get

# Run on a connected device or emulator
flutter run

# Build a release APK
flutter build apk --release
```

## How It Works

1. **Splash screen** checks if a user is already logged in — if yes, it goes straight to Home, otherwise to Login.
2. **Register** creates an account with a hashed password and a security question for password recovery.
3. **Home** shows your balance, monthly income/expense, budget progress and recent transactions.
4. Tap the **+** button to add a transaction; Home and Stats refresh automatically.
5. **Stats** visualizes this month's spending by category, and the summary can be shared from there.

## Developer

<div align="center">

**Daniyal Mustafa**

Full Stack Developer (MERN Stack) · Flutter Developer

[![GitHub](https://img.shields.io/badge/GitHub-daniyalrajput599-181717?logo=github&logoColor=white)](https://github.com/daniyalrajput599)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Daniyal%20Mustafa-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/daniyal-mustafa-519129403)

</div>

---

<div align="center">

Made with Flutter by Daniyal Mustafa

</div>
