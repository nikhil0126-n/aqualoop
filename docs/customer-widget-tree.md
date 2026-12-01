# AquaLoop — Customer Side Widget Tree Reference

Every screen below is the **actual** widget tree in the code, not an idealised
version. Line references point at the real source.

Files live in `lib/screens/customer/` unless noted otherwise.

---

## 0. App root

```
runApp → AquaLoopApp (lib/main.dart)                    ← StatelessWidget
└── MaterialApp
    ├── theme: ThemeData(primaryColor: AppColors.primary)
    ├── home: SplashScreen                    ← default "/" route
    └── onGenerateRoute: AppRoutes.onGenerateRoute   ← named routes table
```

`AppRoutes` (`lib/utils/app_routes.dart`) holds the `Map<String, WidgetBuilder>`
plus the `onGenerateRoute` switch. Unknown names fall back to `SplashScreen`.

---

## 1. Navigation shell — `HomeScreen` (StatefulWidget)

`HomeScreen` is the container. It does **not** push a new route per tab; it
swaps the body.

```
Scaffold
├── body: pages[selectedIndex]          ← a fixed List<Widget>, index 0..4
└── bottomNavigationBar: BottomNavigationBar
    ├── type: fixed
    ├── selectedItemColor: AppColors.primary
    └── items: 5 × BottomNavigationBarItem
        0 home_outlined / home         "Home"
        1 water_drop_outlined          "Products"
        2 shopping_cart_outlined       "Cart"
        3 receipt_long_outlined        "Orders"
        4 person_outline               "Profile"
```

```dart
final List<Widget> pages = const [
  HomeContent(),      // 0
  ProductScreen(),    // 1
  CartScreen(),       // 2
  MyOrdersScreen(),   // 3
  ProfileScreen(),    // 4
];
```

> **Viva point:** `setState(() => selectedIndex = i)` is all that changes tabs.
> No `Navigator` involved, so tab state (like a selected filter) is rebuilt each
> switch because these are `const` children in a list.

---

## 2. Home tab — `HomeContent` (StatefulWidget)

State: `TextEditingController searchController`.

```
SafeArea
└── SingleChildScrollView  (padding: fromLTRB(18, 10, 18, 25))
    └── Column  (crossAxisAlignment: start)
        ├── Row (spaceBetween)                          ← HEADER
        │   ├── Column (start)
        │   │   ├── Row
        │   │   │   ├── Text 'Aqua'   (secondary, 22, bold)
        │   │   │   └── Text 'Loop'   (primary, 22, bold)
        │   │   ├── SizedBox(3)
        │   │   └── Text 'Pure Water Delivery' (11, grey)
        │   └── Row
        │       ├── IconButton(notifications_none)
        │       └── IconButton(shopping_cart_outlined) → push CartScreen
        ├── SizedBox(25)
        ├── Text 'Hello, User 👋'   (25, bold)
        ├── SizedBox(5)
        ├── Text 'What would you like today?' (14, grey)
        ├── SizedBox(18)
        │
        ├── TextField                                  ← SEARCH
        │   ├── controller: searchController
        │   ├── onChanged: setState                     (display only)
        │   └── InputDecoration
        │       ├── hintText: 'Search for water...'
        │       ├── prefixIcon: Icon(search, primary)
        │       ├── suffixIcon: clearSearchButton      ← only if text non-empty
        │       └── OutlineInputBorder(radius 15, borderSide none)
        ├── SizedBox(25)
        │
        ├── Row (spaceBetween)                          ← CATEGORIES title
        │   ├── Text 'Categories' (20, bold)
        │   └── TextButton 'See All' → push ProductScreen
        ├── SizedBox(10)
        ├── SizedBox(height: 120)
        │   └── SingleChildScrollView(horizontal)
        │       └── Row
        │           ├── CategoryCard('20L Water')
        │           ├── CategoryCard('1L Water')
        │           ├── CategoryCard('500ml')
        │           └── CategoryCard('Premium')
        ├── SizedBox(25)
        │
        ├── Container                                  ← PROMO BANNER
        │   ├── width: double.infinity, padding 18
        │   ├── decoration: LinearGradient(primary → secondary), radius 20
        │   └── Row
        │       ├── Expanded
        │       │   └── Column (start)
        │       │       ├── Text 'Pure Water,\nDelivered Fast!' (white, 20, bold)
        │       │       ├── SizedBox(8)
        │       │       ├── Text 'Get fresh water at\nyour doorstep.' (white, 13)
        │       │       ├── SizedBox(12)
        │       │       └── ElevatedButton 'Shop Now' → push ProductScreen
        │       ├── SizedBox(10)
        │       └── Icon(water_drop, white, 90)
        ├── SizedBox(28)
        │
        ├── Row (spaceBetween)                          ← POPULAR PRODUCTS title
        │   ├── Text 'Popular Products'
        │   └── TextButton 'See All' → push ProductScreen
        ├── SizedBox(10)
        │
        ├── productsSection                            ← chosen by branch below
        │   ├── if empty  → Padding(30) > Center > Text 'No products found'
        │   └── else      → SizedBox(height: 265)
        │                   └── ListView.builder(horizontal, itemPad right 14)
        │                       └── ProductCard(product)
        ├── SizedBox(25)
        │
        ├── Text 'Why AquaLoop?' (20, bold)
        ├── SizedBox(15)
        └── Row
            ├── benefitCard(Icons.verified, 'Pure Water')
            ├── benefitCard(Icons.local_shipping, 'Fast Delivery')
            └── benefitCard(Icons.support_agent, '24/7 Support')
```

`benefitCard()` returns `Expanded > Container (white, radius 15) > Column >
[Icon(28, primary), SizedBox(8), Text(11, w600)]`.

> **Viva point:** `searchController.text.isNotEmpty` decides whether
> `suffixIcon` is null — a conditional widget, not a visibility flag. And
> `filteredProducts` is just `allProducts`; search does not filter yet.

---

## 3. Products tab — `ProductScreen` (StatefulWidget)

State: a local `List<Map<String,dynamic>> products` (4 entries), and
`filteredProducts` is always the whole list.

```
Scaffold
├── appBar: AppBar
│   ├── title: Text 'Products' (bold), centerTitle: false
│   └── backgroundColor transparent, elevation 0
└── body: SingleChildScrollView (padding 18)
    └── Column (start)
        ├── TextField                                  ← SEARCH (no controller)
        │   └── InputDecoration: hint 'Search water products',
        │       prefixIcon search, filled white, OutlineInputBorder r15
        ├── SizedBox(25)
        ├── Text 'Categories' (20, bold)
        ├── SizedBox(15)
        ├── SingleChildScrollView(horizontal)
        │   └── Row
        │       ├── categoryButton('All')      ← isSelected (primary bg)
        │       ├── categoryButton('20L')
        │       ├── categoryButton('1L')
        │       └── categoryButton('500ml')
        ├── SizedBox(25)
        ├── Text 'All Products' (20, bold)
        ├── SizedBox(15)
        └── GridView.builder
            ├── shrinkWrap: true
            ├── physics: NeverScrollableScrollPhysics()   ← lets outer scroll drive it
            ├── SliverGridDelegateWithFixedCrossAxisCount
            │   ├── crossAxisCount: 2
            │   ├── crossAxisSpacing: 12, mainAxisSpacing: 15
            │   └── childAspectRatio: 0.70
            └── itemBuilder → productCard(product)
```

`categoryButton(String)` → `Container(margin right 10, padding h20 v10,
border primary, radius 20, color = selected ? primary : white) > Text`.
`isSelected` is hard-coded `category == 'All'`.

`productCard(Map)`:

```
Container (white, radius 18, boxShadow blur 8 spread 2)
└── Padding 12
    └── Column (start)
        ├── Expanded → Container (full width, Color(0xFFEFFFFF), radius 15)
        │              └── Icon(product['icon'], 75, primary)
        ├── SizedBox(10)
        ├── Text product['name']  (maxLines 2, ellipsis, 15 bold)
        ├── SizedBox(5)
        ├── Text '₹price' (18, bold, secondary)
        ├── SizedBox(8)
        └── SizedBox(width: inf, height: 38)
            └── ElevatedButton 'Add to Cart' → SnackBar only
```

> **Viva point:** `shrinkWrap + NeverScrollableScrollPhysics` is the standard
> trick for a grid **inside** a `SingleChildScrollView` — two scrollables would
> otherwise fight for the same axis.

---

## 4. Product details — `ProductDetailsScreen` (StatefulWidget)

Constructor: `required String name, double price, String category, IconData icon`.
State: `int quantity = 1`.

```
Scaffold
├── appBar: AppBar  title 'Product Details' (transparent, elevation 0)
└── body: SingleChildScrollView (padding 18)
    └── Column (start)
        ├── Container (width inf, height 280, Color(0xFFEFFFFF), radius 25)
        │   └── Icon(widget.icon, 150, primary)
        ├── SizedBox(25)
        ├── Text widget.name (25, bold)
        ├── SizedBox(8)
        ├── Text widget.category (15, grey)
        ├── SizedBox(15)
        ├── Text '₹price' (25, bold, secondary)
        ├── SizedBox(12)
        ├── Row                                    ← RATING
        │   ├── Icon(star) ×4  (amber, 22)
        │   ├── Icon(star_half)
        │   ├── SizedBox(8)
        │   └── Text '4.8 (120 Reviews)' (grey)
        ├── SizedBox(25)
        ├── Text 'Description' (20, bold)
        ├── SizedBox(8)
        ├── Text 'Pure and fresh drinking water …' (15, grey, height 1.5)
        ├── SizedBox(25)
        ├── Text 'Quantity' (20, bold)
        ├── SizedBox(12)
        ├── Row                                    ← QUANTITY STEPPER
        │   ├── Container(white, primary border, r10)
        │   │   └── IconButton(remove) → decreaseQuantity()  [min 1]
        │   ├── SizedBox(20)
        │   ├── Text '$quantity' (22, bold)
        │   ├── SizedBox(20)
        │   └── Container(primary, r10)
        │       └── IconButton(add, white) → increaseQuantity()
        ├── SizedBox(25)
        ├── Container (padding 15, Color(0xFFEFFFFF), r15)
        │   └── Row (spaceBetween)
        │       ├── Text 'Total' (18, bold)
        │       └── Text '₹totalPrice' (20, bold, secondary)
        ├── SizedBox(20)
        ├── SizedBox(w inf, h 52)
        │   └── ElevatedButton 'ADD TO CART'
        │       → addToCart(Product(...), quantity) + SnackBar
        ├── SizedBox(12)
        ├── SizedBox(w inf, h 52)
        │   └── OutlinedButton 'BUY NOW'
        │       → addToCart(...) then push CheckoutScreen
        └── SizedBox(25)
```

`totalPrice = widget.price * quantity` is computed **inside** `build`, so it
re-derives every time `setState` fires on the stepper.

---

## 5. Cart tab — `CartScreen` (StatefulWidget)

The body is assigned to a local `Widget body` **before** `build` returns —
a ternary-style branch.

```
Scaffold
├── appBar: AppBar title 'My Cart' (transparent, elevation 0)
└── body: body
```

**Branch A — `cartItems.isEmpty`:**

```
EmptyCart (StatelessWidget)
└── Center
    └── Column (mainAxisAlignment center)
        ├── Icon(shopping_cart_outlined, 90, grey.shade400)
        ├── SizedBox(20)
        ├── Text 'Your Cart is Empty' (22, bold)
        ├── SizedBox(8)
        └── Text 'Add some water products to continue.' (grey)
```

**Branch B — cart has items:**

```
Column
├── Expanded
│   └── ListView.builder (padding 18, itemCount: cartItems.length)
│       └── cartItem(index)
└── Container                                 ← BOTTOM SUMMARY
    ├── padding 20, white, boxShadow blur 10
    └── Column
        ├── priceRow('Subtotal', ₹getCartTotal())
        ├── SizedBox(8)
        ├── priceRow('Delivery', ₹10)
        ├── Divider(height: 25)
        ├── priceRow('Total', ₹grandTotal, bold: true)
        ├── SizedBox(15)
        └── SizedBox(w inf, h 52)
            └── ElevatedButton 'PROCEED TO CHECKOUT' → push CheckoutScreen
```

`cartItem(index)`:

```
Container (margin bottom 15, padding 12, white, r18, shadow)
└── Row
    ├── Container (75 × 75, Color(0xFFEFFFFF), r15)
    │   └── Icon(water_drop, 45, primary)
    ├── SizedBox(12)
    ├── Expanded
    │   └── Column (start)
    │       ├── Text item.product.name  (maxLines 2, ellipsis, 15 bold)
    │       ├── SizedBox(5)
    │       ├── Text '₹price' (17, bold, secondary)
    │       ├── SizedBox(8)
    │       └── Row                      ← inline qty controls
    │           ├── quantityButton(remove) → setState(decreaseQuantity(index))
    │           ├── Padding(h 15) > Text '$quantity' (16 bold)
    │           └── quantityButton(add)    → setState(increaseQuantity(index))
    └── IconButton(delete_outline, red) → setState(removeFromCart(index))
```

`quantityButton()` = `InkWell > Container(30×30, Color(0xFFEFFFFF), r8) > Icon(18)`.
`priceRow(title, price, {bold})` = `Row(spaceBetween) > [Text, Text]` where
`bold` switches fontSize 15→18/20 and colour to `secondary`.

> **Viva point:** `Expanded > ListView` is what pins the summary bar to the
> bottom while the item list scrolls in the remaining space.

---

## 6. Checkout — `CheckoutScreen` (StatefulWidget)

State: `addressController`, `String paymentMethod = 'Cash on Delivery'`,
`bool placingOrder`. `dispose()` releases the controller.

```
Scaffold
├── appBar: AppBar title 'Checkout' (bold)
└── body: SingleChildScrollView (padding 18)
    └── Column (start)
        ├── Text 'Delivery Address' (20, bold)
        ├── SizedBox(12)
        ├── TextField
        │   ├── controller: addressController, maxLines: 2
        │   └── InputDecoration(hint 'Delivery address',
        │       prefixIcon location_on_outlined, OutlineInputBorder)
        │       ← optional: no validator, no prefix label
        ├── SizedBox(25)
        ├── Text 'Payment Method' (20, bold)
        ├── SizedBox(12)
        ├── paymentOption(Icons.money, 'Cash on Delivery')
        ├── paymentOption(Icons.credit_card, 'Online Payment')
        ├── SizedBox(25)
        ├── Text 'Order Summary' (20, bold)
        ├── SizedBox(15)
        ├── summaryRow('Subtotal', ₹getCartTotal())
        ├── summaryRow('Delivery', ₹10)
        ├── Divider()
        ├── summaryRow('Total', ₹total, bold: true)
        ├── SizedBox(25)
        └── SizedBox(w inf, h 52)
            └── ElevatedButton
                ├── onPressed: placingOrder || cartItems.isEmpty ? null : submitOrder
                ├── style: primary bg, white fg, radius 15
                └── child: buttonChild
                    ├── placingOrder → SizedBox(22×22) > CircularProgressIndicator
                    └── otherwise   → Text 'PLACE ORDER' (bold)
```

`paymentOption(icon, title)`:

```
Card (margin bottom 10)
└── InkWell (radius 4, onTap → setState(paymentMethod = title))
    └── Padding 15
        └── Row
            ├── Icon(icon, primary)
            ├── SizedBox(15)
            ├── Expanded > Text(title)
            └── Icon(radio_button_checked | radio_button_unchecked)
                colour: selected ? primary : grey
```

`submitOrder()` sequence:

1. `setState(placingOrder = true)`
2. copy `cartItems` → `List<CartOrderItem>`
3. `placeOrder(items, total: getCartTotal()+10, address, paymentMethod)`
4. `clearCart()`
5. `SnackBar('Order placed successfully')`
6. read `orders.first.id` (strip `#`) → `pushReplacement(OrderSuccessScreen)`

> **Viva point:** the button's `onPressed` is `null` while placing or when the
> cart is empty — that is how it greys out, not via `onTap` swallowing.

---

## 7. Address book — `AddressScreen` (StatefulWidget)

State: `int selectedAddress = 0`, plus a local `addresses` list of 2 maps.

```
Scaffold
├── appBar: AppBar title 'Delivery Address'
└── body: Padding 18
    └── Column
        ├── Expanded
        │   └── ListView.builder (itemCount: addresses.length)
        │       └── GestureDetector (onTap → setState(selectedAddress = index))
        │           └── Container
        │               ├── margin bottom 15, padding 16, white, r18
        │               └── border: selected ? primary (width 2) : transparent
        │               └── Row (crossAxisAlignment start)
        │                   ├── Icon(home | work, primary)
        │                   ├── SizedBox(15)
        │                   ├── Expanded > Column (start)
        │                   │   ├── Text address['title'] (17, bold)
        │                   │   ├── SizedBox(5)
        │                   │   └── Text address['address'] (grey, height 1.4)
        │                   └── Icon(radio_button_checked | unchecked)
        ├── SizedBox(w inf, h 52)
        │   └── OutlinedButton.icon  'ADD NEW ADDRESS'
        │       → showAddAddressDialog(context)
        ├── SizedBox(12)
        └── SizedBox(w inf, h 52)
            └── ElevatedButton 'SELECT ADDRESS' → Navigator.pop(context)
```

The dialog (`showAddAddressDialog`):

```
AlertDialog
├── title: Text 'Add New Address'
├── content: TextField (maxLines 3, hint 'Enter your address')
└── actions
    ├── TextButton 'Cancel'   → Navigator.pop
    └── ElevatedButton 'Save' → Navigator.pop + SnackBar('Address added')
```

> **Viva point:** `showDialog` returns a `Future<T?>`; here both buttons just
> `pop`, whereas Profile's logout dialog pops a **value** (`true`/`false`) that
> the awaiting code checks.

---

## 8. Orders tab — `MyOrdersScreen` (StatelessWidget)

```
Scaffold
├── appBar: AppBar title 'My Orders' (transparent, elevation 0)
└── body: orders.isEmpty
    ├── true  → Center > Text 'No orders yet' (grey)
    └── false → ListView.builder (padding 18)
                └── orderCard(context, orders[index])
```

`orderCard(context, order)`:

```
Card (margin bottom 14)
└── InkWell (radius 12, onTap → push TrackOrderScreen(orderId))
    └── Padding 16
        └── Column (start)
            ├── Row (spaceBetween)
            │   ├── Text order.id (bold)                    ← '#1025'
            │   └── Row
            │       ├── Text 'Placed' (success, bold)
            │       ├── SizedBox(8)
            │       └── Icon(location_on_outlined, 18, secondary)
            ├── SizedBox(8)
            ├── Text dateLabel(order.date) (grey)
            ├── Divider(height: 24)
            ├── Text itemText                 ← built by a for-loop, "Name x 2, …"
            ├── SizedBox(8)
            ├── Text order.paymentMethod (grey)
            ├── SizedBox(10)
            ├── Row (spaceBetween)
            │   ├── Text 'Total' (bold)
            │   └── Text '₹total' (bold, secondary)
            ├── SizedBox(6)
            └── Text 'Tap to track this order' (grey, 11)
```

`dateLabel` formats `d/m/y at HH:mm` with `padLeft(2, '0')`.

---

## 9. Track order — `TrackOrderScreen` (StatelessWidget)

Constructor: `String orderId` (default `'1025'`).

```
Scaffold
├── appBar: AppBar title 'Track Order' (transparent, elevation 0)
└── body: SingleChildScrollView (padding 20)
    └── Column (start)
        ├── Container (width inf, padding 18, white, r18)      ← ORDER NUMBER
        │   └── Row
        │       ├── Container (55×55, lightBlue, r12) > Icon(receipt_long, primary)
        │       ├── SizedBox(15)
        │       └── Column (start)
        │           ├── Text 'Order Number' (grey)
        │           ├── SizedBox(4)
        │           └── Text '#$orderId' (18, bold)
        ├── SizedBox(25)
        ├── Text 'Order Status' (21, bold)
        ├── SizedBox(20)
        │
        ├── statusItem('Order Placed',     'Your order has been placed',   check,            completed, isFirst)
        ├── statusItem('Order Accepted',   'Supplier accepted your order', check,            completed)
        ├── statusItem('Preparing',        'Your order is being prepared', check,            completed)
        ├── statusItem('Out for Delivery', 'Your order is on the way',     local_shipping,   completed)
        ├── statusItem('Delivered',        'Waiting for delivery',         home,             NOT completed, isLast)
        │
        ├── SizedBox(20)
        ├── Text 'Delivery Address' (20, bold)
        ├── SizedBox(12)
        └── Container (width inf, padding 18, white, r18)
            └── Row (crossAxisAlignment start)
                ├── Icon(location_on, primary)
                ├── SizedBox(12)
                └── Expanded > Text 'Your selected delivery address' (height 1.5)
```

`statusItem(...)` — the vertical timeline:

```
Row (crossAxisAlignment: start)
├── Column
│   ├── Container (45×45, circle)
│   │   └── color: completed ? primary : grey.shade200
│   │   └── Icon(icon, white if completed else grey, 22)
│   └── if (!isLast)
│       └── Container (width 2, height 55)      ← the connector line
│           color: completed ? primary : grey.shade300
├── SizedBox(15)
└── Expanded
    └── Padding (top 4, bottom 20)
        └── Column (start)
            ├── Text title    (bold; black if completed else grey)
            ├── SizedBox(5)
            └── Text subtitle (grey, 13)
```

> **Viva point:** `if (!isLast)` inside a children list is a **collection-if** —
> Dart's collection syntax for conditional children, no `.toList()` needed.

---

## 10. Order success — `OrderSuccessScreen` (StatelessWidget)

Constructor: `String orderId` (default `'1025'`).

Scrollable + `LayoutBuilder` so a short screen scrolls instead of overflowing.

```
Scaffold
└── body: SafeArea
    └── LayoutBuilder
        └── SingleChildScrollView (padding 25,
                                  keyboardDismissBehavior: onDrag)
            └── ConstrainedBox (minHeight: constraints.maxHeight - 50)
                └── Column (mainAxisAlignment: center)
                    ├── Container (110×110, Color(0xFFEFFF0), circle)
                    │   └── Icon(check_circle, 85, green)
                    ├── SizedBox(30)
                    ├── Text 'Order Placed!' (28, bold, center)
                    ├── SizedBox(10)
                    ├── Text 'Successfully!' (22, bold, primary, center)
                    ├── SizedBox(15)
                    ├── Text 'Your order #$orderId has been placed successfully.'
                    │       (grey, 15, height 1.5, center)
                    ├── SizedBox(30)
                    ├── Container (width inf, padding 18, white, r18, shadow)
                    │   └── Column
                    │       ├── Text 'Estimated Delivery' (grey, center)
                    │       ├── SizedBox(8)
                    │       └── Text 'Today, 5:00 PM' (18, bold, center)
                    ├── SizedBox(35)
                    ├── SizedBox(w inf, h 52)
                    │   └── ElevatedButton 'TRACK ORDER'
                    │       → pushReplacement(TrackOrderScreen(orderId))
                    ├── SizedBox(12)
                    └── SizedBox(w inf, h 52)
                        └── OutlinedButton 'CONTINUE SHOPPING'
                            → pushAndRemoveUntil(HomeScreen, (r) => false)
```

> **Viva point:** `LayoutBuilder` gives you `constraints.maxHeight`, and
> `ConstrainedBox(minHeight:)` inside a `SingleChildScrollView` is the recipe
> for "centre when it fits, scroll when it doesn't".

---

## 11. Notifications — `NotificationsScreen` (StatelessWidget)

Local `notifications` list of 4 maps (`title`, `message`, `icon`).

```
Scaffold
├── appBar: AppBar title 'Notifications' (transparent, elevation 0)
└── body: body
    ├── notifications.isEmpty → Center > Text 'No notifications'
    └── else → ListView.builder (padding 18)
        └── Container (margin bottom 12, padding 15, white, r16, shadow)
            └── Row (crossAxisAlignment start)
                ├── Container (48×48, lightBlue, circle) > Icon(icon, primary)
                ├── SizedBox(12)
                └── Expanded > Column (start)
                    ├── Text title (15, bold)
                    ├── SizedBox(5)
                    ├── Text message (grey, height 1.4)
                    └── Text 'Just now' (11, grey)
```

Casts are explicit because the map is `Map<String, Object>`:
`notification['icon'] as IconData`, `notification['title'] as String`.

---

## 12. Profile tab — `ProfileScreen` (StatelessWidget)

```
Scaffold
├── appBar: AppBar title 'Profile' (transparent, elevation 0)
└── body: ListView (padding 18)
    ├── Container (padding 20, lightBlue, r18)          ← USER CARD
    │   └── Row
    │       ├── CircleAvatar (radius 30, primary)
    │       │   └── Icon(person, white, 32)
    │       ├── SizedBox(15)
    │       └── Column (start)
    │           ├── Text user?.name ?? 'Guest User'      (20, bold)
    │           ├── SizedBox(4)
    │           └── Text user?.email ?? 'user@example.com' (grey)
    ├── SizedBox(20)
    ├── profileOption(location_on_outlined, 'Delivery Address', danger=false) → push AddressScreen
    ├── profileOption(notifications_none,  'Notifications',    danger=false) → push NotificationsScreen
    ├── profileOption(help_outline,        'Help & Support',   danger=false) → SnackBar phone number
    └── profileOption(logout,              'Log Out',          danger=true)  → logout(context)
```

`profileOption(icon, title, danger, onTap)`:

```
Card (margin bottom 10)
└── ListTile
    ├── leading: Icon(icon, danger ? danger : primary)
    ├── title:   Text(title, danger ? danger : black)
    ├── trailing: Icon(chevron_right)
    └── onTap: onTap          ← null disables the tile
```

`logout(context)`:

```
Future<void> logout(BuildContext context) async
├── confirmed = await showDialog<bool>(AlertDialog
│     title  'Log Out'
│     content 'Are you sure you want to log out?'
│     actions:
│       TextButton 'Cancel'  → Navigator.pop(context, false)
│       TextButton 'Logout'  → Navigator.pop(context, true)   (danger colour)
│   )
├── if (confirmed != true || !context.mounted) return;
├── loggedInUser = null
└── Navigator.pushAndRemoveUntil(LoginScreen, (route) => false)
```

> **Viva point:** `await` on `showDialog` is the idiomatic dialog pattern, and
> `pushAndRemoveUntil(..., (route) => false)` is what makes the Back button
> close the app instead of returning to Home.

---

## Reusable widgets (used by the customer side)

### `ProductCard` — `lib/widgets/product_card.dart`

```
GestureDetector (onTap → push ProductDetailsScreen(name, price, category, icon))
└── Container (width 175, padding 12, white, r18, boxShadow offset (0,3))
    └── Column (start)
        ├── Container (height 125, full width, lightBlue, r15)
        │   └── Icon(water_drop, 75, primary)
        ├── SizedBox(10)
        ├── Text product.name (maxLines 2, ellipsis, 14, bold)
        ├── SizedBox(5)
        ├── Row [ Icon(star, 16, amber), SizedBox(3), Text rating (12, grey) ]
        ├── SizedBox(7)
        └── Row (spaceBetween)
            ├── Text '₹price' (17, bold, secondary)
            └── Container (primary, r9) > Icon(add, white, 22)
```

### `CategoryCard` — `lib/widgets/category_card.dart`

```
GestureDetector (onTap)
└── Container (width 90, padding v12 h8, margin right 12,
               white, r15, border lightBlue)
    └── Column
        ├── Container (45×45, lightBlue, circle) > Icon(icon, primary, 25)
        ├── SizedBox(8)
        └── Text title (12, w600)
```

### `CustomButton` — `lib/widgets/custom_button.dart`

```
SizedBox (width: double.infinity, height: height [default 52])
└── ElevatedButton  (or OutlinedButton when isOutlined)
    └── child:
        ├── isLoading  → SizedBox(22×22) > CircularProgressIndicator
        └── otherwise  → Row(mainAxisSize: min, mainAxisAlignment: center)
                          ├── [Icon(icon, 20), SizedBox(8)]   ← only if icon != null
                          └── Text(label, bold, letterSpacing 0.5)
```

---

## Patterns to quote in the viva

| Pattern | Where |
|---|---|
| `StatefulWidget` + `setState` for local UI state | quantity stepper, cart qty, selected address/payment, tab index |
| `StatelessWidget` | MyOrders, TrackOrder, OrderSuccess, Notifications, Profile |
| Conditional widget assignment (`Widget body; if (…)`) | Cart, MyOrders, Notifications, Checkout button child |
| `SingleChildScrollView` + `Column` | Home, Products, Details, Checkout, Track, OrderSuccess, all auth screens |
| `Expanded > ListView` for fixed footer | Cart summary, Address buttons |
| `shrinkWrap + NeverScrollableScrollPhysics` | Product grid inside a scroll view |
| `ListView.builder` for data lists | cart items, orders, notifications, addresses, horizontal products |
| `itemBuilder` returning a private method (`cartItem(i)`) | every list |
| `showDialog` awaited as a `Future<bool>` | Profile logout, Address dialog |
| `ScaffoldMessenger.showSnackBar` for feedback | add to cart, address added, help |
| `pushAndRemoveUntil(..., (route) => false)` to clear the stack | logout → Login, Continue Shopping → Home |
| `pushReplacement` when the new screen should replace the current one | Checkout → OrderSuccess, OrderSuccess → Track, OTP → SetNewPassword |
| Global mutable state in `lib/data/app_data.dart` (`cartItems`, `orders`, `loggedInUser`) instead of a state package | everywhere |

## Likely follow-up questions

1. **Why does Home use a `List<Widget>` and not `Navigator` for tabs?**
   Tabs are peers — swapping the body keeps each tab's own navigator-free state
   cheap, and the `BottomNavigationBar` stays mounted.

2. **Why does Checkout's address field have no validator?**
   The order flow was deliberately simplified: `placeOrder()` accepts an empty
   address, so `PLACE ORDER` is only disabled while the cart is empty or an
   order is already being placed.

3. **What happens to the `TextEditingController`s?**
   `CheckoutScreen` and `OtpScreen` override `dispose()` to release theirs.
   `ProfileScreen` is stateless so it holds no controllers — it reads the
   `loggedInUser` global directly.

4. **Where is the app's data stored?**
   In memory only, in `lib/data/app_data.dart` as top-level variables. Nothing
   persists across a restart.

5. **Which screen is a `StatelessWidget` but still mutates something?**
   `MyOrdersScreen` and `TrackOrderScreen` don't mutate; `ProfileScreen`
   mutates the `loggedInUser` global (allowed because it's a top-level
   variable, not widget state).
