# Gelion Admin

A premium **Flutter Web** admin panel for the **Gelion** ecommerce project.
Real-time, responsive, production-ready, and powered by Firebase.

> Connects to the same Firestore that your mobile app uses, so every order
> placed from the mobile app appears in the admin panel **instantly**, and
> every admin update is pushed back to users in real time.

---

## Tech stack

| Concern            | Choice                                              |
| ------------------ | --------------------------------------------------- |
| Framework          | Flutter Web                                         |
| State management   | `flutter_riverpod`                                  |
| Routing            | `go_router` with auth guards                        |
| Auth               | `firebase_auth`                                     |
| Database           | `cloud_firestore` (real-time streams)               |
| Storage            | `firebase_storage` (image upload)                   |
| Charts             | `fl_chart` (line, bar, donut)                       |
| Fonts              | Google Fonts (`Plus Jakarta Sans`)                  |
| Architecture       | Clean: `core/`, `data/`, `features/`, `app/`        |

## Project structure

```
lib/
├── main.dart                  # App bootstrap, Firebase init, providers
├── firebase_options.dart      # Gelion Firebase config
├── app/
│   ├── app.dart               # MaterialApp.router
│   └── router.dart            # GoRouter + ShellRoute + auth guard
├── core/
│   ├── theme/                 # AppColors, AppTheme, ThemeController
│   ├── utils/                 # Responsive, Formatters
│   └── widgets/               # AdminShell, Sidebar, StatCard, Soft cards…
├── data/
│   ├── models/                # Product, Category, AppBanner, AppOrder, AppUser
│   └── services/              # Auth, Product, Category, Banner, Order, Analytics, Storage
└── features/
    ├── auth/                  # Login page
    ├── dashboard/             # Live stats, revenue chart, recent orders
    ├── orders/                # Orders list + detail + status updates
    ├── products/              # CRUD + image upload + grid
    ├── categories/            # CRUD + icon + image
    ├── banners/               # CRUD + discount + CTA
    ├── analytics/             # Bar/Donut + top products + CSV export
    └── settings/              # Profile, password, theme, notifications, Firebase
```

## Firestore collections used

The admin panel reads and writes from the exact collections that the mobile
app uses:

- `products` — full CRUD, popular/availability toggles
- `categories` — full CRUD with icon + image
- `banners` — full CRUD with discount + CTA
- `orders` — real-time stream + status transitions + timeline
- `users` — admin profile + customer info

### Mirrors the mobile app's functions

| Mobile function           | Admin service method                              |
| ------------------------- | ------------------------------------------------- |
| `getProductsByCategory()` | `ProductService.getProductsByCategory(categoryId)`|
| `getPopularProducts()`    | `ProductService.getPopularProducts()`             |
| `placeOrder()`            | `OrderService` (admin reads & updates orders)     |
| `createProduct()`         | `ProductService.createProduct(product)`           |
| `searchProducts()`        | `ProductService.searchProducts(query)`            |
| `getCategories()`         | `CategoryService.getCategories()`                 |

## Features

### 1. Login (`/login`)

- Firebase email/password authentication
- Beautiful split-screen layout (brand panel + form) with animations
- Inline validation, error mapping, password visibility toggle
- Forgot-password reset email
- Auto-redirect to dashboard once authenticated

### 2. Dashboard (`/`)

- Hero KPI cards: revenue, orders, pending, customers, products
- Live revenue line chart (last 7 days)
- Top-categories donut
- Recent orders feed (real-time)
- Popular products feed
- 100% Firestore streams

### 3. Orders (`/orders`)

- Real-time table with filtering by status (Pending → Cancelled)
- Search by order #, customer, email, phone
- Bulk popup menu to change status (auto-writes timeline event)
- Order detail page (`/orders/:id`) with items, customer, address, timeline,
  payment, status updates

### 4. Products (`/products`)

- Grid layout with image, price, category, stock, popular & availability toggles
- Full create/edit dialog with image upload (Firebase Storage)
- Search + category filter chips
- One-click delete with confirmation

### 5. Categories (`/categories`)

- Card grid with icon, image, status, display order
- Create/edit dialog with icon picker and image upload

### 6. Banners (`/banners`)

- Banner rows with hero image, discount badge, CTA, target, active toggle
- Create/edit dialog with image upload

### 7. Analytics (`/analytics`)

- KPI cards: today's revenue, AOV, active customers, conversion
- Daily revenue bar chart
- Top categories donut
- Best-selling products with rank, units, revenue
- One-click **CSV export to clipboard**

### 8. Settings (`/settings`)

- Profile editor with avatar upload
- Change password (re-authentication)
- Theme switcher (Light / Dark / System)
- Notification preferences (saved to local prefs)
- Firebase project info card

## UI principles

- **Theme**: orange + cream + white luxury
- **Typography**: Plus Jakarta Sans (premium look)
- **Surfaces**: soft cards (22px radius) with low-amber shadows
- **Sidebar**: collapses on tablet, becomes a drawer on mobile
- **Topbar**: search, notifications (with badge), theme toggle, logout
- **Responsive**: every page adapts to mobile / tablet / desktop / wide
- **Loading states**: skeletons + circular indicators
- **Empty states**: dedicated illustrated components

## Run locally

```bash
flutter pub get
flutter run -d chrome
```

## Build for production

```bash
flutter build web --release
```

The build is deployed from `build/web`.

## Notes

- **Real-time everywhere**: all list screens use `Stream<List<…>>` providers so
  any change in Firestore is reflected immediately, both for orders coming in
  from the mobile app and for admin updates.
- **Cross-platform field tolerance**: Firestore models accept multiple shapes
  for dates and field names (e.g. `imageUrl` vs `image`, `customerName` vs
  `userName`) to be friendly with whatever your mobile app already writes.
- **No UI overflow**: every page is wrapped in `SingleChildScrollView`, grids
  use `LayoutBuilder` for responsive column counts.
