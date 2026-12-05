# Mirza Shop — Master Blueprint (Full English Translation of the Specification PDF)

> Faithful, complete English translation of the original Persian specification PDF (230 pages).
> Page markers `[p.N]` refer to the original PDF pages. Nothing has been omitted or shortened.
> This document is the permanent master blueprint for the project.

---

[p.1]
Certainly. This project deserves to be designed like a real piece of software. I'll start here. This is Version 1 of the official Mirza Shop document.

---

Official Design Document of the Mirza Shop Project (Mirza Shop)

Version: 1.0
Project name: Mirza Shop
Project type: Store product and price management software (offline)

---

## 1. Project Introduction

Goal

Mirza Shop is a professional software for registering, managing, searching and displaying store product information.

This program is designed for supermarkets, hypermarkets, stationery stores, cosmetics stores, dairy shops, food stores and almost any kind of store.

The program must have a completely modern, fast and professional appearance and must be able to work without the internet.

---

## 2. Main Goals

[p.2]
The program must be able to:

- Register products
- Register prices
- Register barcodes
- Scan barcodes
- Display product information
- Fast search
- Store images
- Categorize products
- Run completely offline
- Run on Android
- Run on Windows
- Phone–computer connection

[p.3]
---

## 3. Design Principles

The program must not look like tutorial/educational projects.
It must look like professional software on the market.
The program's appearance must be at the level of paid software.

---

## 4. Visual Specifications

Design style:

- Glassmorphism
- Modern UI
- Material Design 3
- Premium UI
- Minimal UI

[p.4]
---

## 5. Coloring

Default theme:

- Matte black
- Dark gray
- White
- Neon blue

Inside settings the user must be able to change the colors.

---

## 6. Animations

All pages must have animations.

For example:

- Fade
- Slide
[p.5]
- Zoom
- Hero Animation
- Ripple Effect
- Button Animation
- Loading Animation

All animations must be smooth and fluid.

---

## 7. Login Page

The program does not need registration (sign-up).

When the program runs:

- A professional Splash Screen is displayed.
- The Mirza Shop logo is in the middle of the page.
- A beautiful animation plays.
[p.6]
- Then it enters the main page.

---

## 8. Main Page

At the top of the page:

- A large Search Bar

Below it:

- The product list

Bottom right:

- A + button
  - for adding a product

Top right:

- Three-dot menu
  - Inside it:
    - Settings
[p.7]
    - Backup
    - Restore
    - About the app

---

## 9. Search

Search must be instantaneous.

The user must be able to find a product by:

- Name
- Barcode
- Product code

---

## 10. Add Product Page

[p.8]
Fields:

- ✅ Product name
- ✅ Price
- ✅ Barcode
- ✅ Product code
- ✅ Category
- ✅ Description
- ✅ Product photo

---

## 11. Barcode

The user must be able to:

- Scan the barcode with the camera.

If the product exists:
[p.9]
display:

- Photo
- Name
- Price
- Category
- Description

If it does not exist:
display:

«This product has not been registered.»

---

## 12. Product Photo

- Ability to select a photo from the gallery
- Display the photo in high quality
- Store inside the local database

[p.10]
---

## 13. Categorization

Ready-made categories:

- Food
- Beverages (drinks)
- Dairy
- Snacks (nuts/sweets – "tanaqolat")
- Chocolates
- Biscuits
- Soft drinks
- Juice
- Stationery
- Detergents
- Cosmetics
[p.11]
- Hygiene
- Rice
- Oil
- Sugar cubes (qand)
- Sugar
- Spices
- Dried fruits & nuts (khoshkbar)
- Tobacco products
- Other

The ability to create a new category must also exist.

---

## 14. Settings

The user must be able to change:
[p.12]
- App color
- Neon color
- Font
- Font size
- Background image
- Light mode
- Dark mode

---

## 15. Windows Version

The Windows version must be exactly the same as the Android version.

---

## 16. Phone and Windows Connection

[p.13]
- The user opens the program on the computer.
- Scans the barcode with the phone.
- The information is displayed on the computer at that very moment.
- Without needing the internet.

---

## 17. Speed

The program must:

- Be extremely fast.
- Work smoothly even with 100 thousand products.
- Have no noticeable delay when searching.

---

## 18. Security

- Information is stored only on the user's device.
[p.14]
- The ability to take a backup copy and restore must exist.

---

Great. From here on we write the document like a professional software company.

---

# Mirza Shop
Official Project Design Document
## Chapter Two
### System Architecture and Complete Features
Version: 1.0

---

### 2.1 Architecture Goal

The program must be designed in such a way that it:

- Is very fast.
[p.15]
- Works without the internet.
- Is easily extensible.
- Is bug-free.
- Is easy to maintain.
- Its appearance is always smooth.

---

### 2.2 Project Technologies

The program is to be built with Flutter.

Programming language:
- Dart

Database:
- SQLite

[p.16]
State management:
- Riverpod

Architecture:
- Clean Architecture

---

### 2.3 Overall Project Structure

```
/lib
  /core
    /config
    /database
    /models
    /services
    /repositories
[p.17]
    /providers
  /features
    /screens
    /widgets
    /animations
    /themes
    /utils
  main.dart
```

All files must be orderly and standard.

---

### 2.4 Splash Page

When the program runs:

- A completely professional page is displayed.

In the middle of the page:
[p.18]
- Mirza Shop logo
- Below the logo
  - A light (glow) animation
- Then the logo gently grows larger.
- Then it enters the main page.

Duration:
- About 2 seconds

---

### 2.5 Home Page

Components:

- Top
  - Search Bar
- Below it
  - Product list
[p.19]
- Bottom
  - Add product button
- Top right
  - Three dots
- Inside the three dots:
  - Settings
  - Backup
  - Restore
  - About the app

---

### 2.6 Search

Search must be Realtime.
It must display results simultaneously with typing.
[p.20]
Search based on:
- Name
- Barcode
- Product code

---

### 2.7 Product Card

Each product must be displayed inside a very beautiful card.

Inside the card:
- Product image
- Product name
- Price
- Barcode
[p.21]
- Category

---

### 2.8 Add Product

The user must be able to:

- Type the name.
- Enter the price.
- Scan the barcode.
- Choose an image.
- Write a description.
- Choose a category.

---

### 2.9 Barcode Scan

It must have two modes.

First mode
[p.22]
- When registering a product
- The barcode is scanned.
- It is automatically placed into the field.

---

Second mode
- Inside the main page
- The user scans the barcode.
- If the product is found:
  - Immediately
  - Photo
  - Name
  - Price
  - Category
  - Description
[p.23]
  - are displayed.

---

### 2.10 Categories

Default categories:

- Food
- Dairy
- Beverages
- Snacks (tanaqolat)
- Stationery
- Detergents
- Hygiene
- Cosmetics
- Canned goods
- Dried fruits & nuts
[p.24]
- Spices
- Soft drinks
- Juice
- Chocolates
- Chewing gum
- Tea
- Coffee
- Rice
- Oil
- Sugar cubes (qand)
- Sugar
- Pasta (macaroni)
- Other

The ability to create a new category must also exist.

[p.25]
---

### 2.11 Product Photos

The user must be able to:

- Select from the gallery.
- Or later change the image.
- The photo is stored in high quality.

---

### 2.12 Settings

The user must be able to:

- Change the primary color
- Change the neon color
- Change the button color
- Change the Search Bar color
- Change the font
[p.26]
- Change the font size
- Change the background image
- Enable Dark Mode
- Enable Light Mode

---

### 2.13 Windows Version

The Windows version must be exactly like the Android version.
All features must be shared.

---

### 2.14 Mobile and Computer Connection

When the Windows version is open:

- The phone connects to it via the local network (Wi-Fi/LAN).
- By scanning a barcode with the phone:
[p.27]
- The information is displayed at that very moment on the computer screen.
- In case of disconnection, the program must display an appropriate message and provide the possibility of reconnecting.

---

### 2.15 Program Quality

The program must:

- Be crash-free.
- Use little memory.
- Run fast.
- Have a smooth user interface.
- Perform well even on weak phones.
- Be ready for developing new features in the future.

Great, now we enter the most important part of the project. If the database is designed correctly, the program will be usable and extensible for years without problems.

---

[p.28]
# Mirza Shop
Official Project Design Document
## Chapter Three
### Professional Database Design
Version 1.0

---

### 3.1 Database Goal

The database must:

- Be completely offline.
- Be very fast.
- Preserve the security of information.
- Have smooth performance even with more than 100 thousand products.
- Be extensible.

[p.29]
Technical suggestion:

- SQLite for local storage.
- Create an Index on name, barcode and product code for fast search.

---

### 3.2 Products Table (Products)

Each product must have these fields:

| Field | Description |
|---|---|
| id | Unique identifier |
| name | Product name |
| price | Price |
| barcode | Barcode |
| productCode | Product code (optional) |
| categoryId | Category identifier |
| description | Description |
| imagePath | Product image path |
| createdAt | Registration date |
| updatedAt | Last edit |

> Note: The image must not be stored inside the database; only the file path is stored.

[p.30]
---

### 3.3 Categories Table (Categories)

| Field | Description |
|---|---|
| id | Identifier |
| name | Category name |
| icon | Category icon |
| color | Category's dedicated color |

---

### 3.4 Settings Table (Settings)

For storing the user's personalization:

- App primary color
- Neon color
- Background color
[p.31]
- Background image
- Font
- Font size
- Light/Dark mode
- App language (for future development)

---

### 3.5 Backup Table (Backup)

Required information:

- Backup creation date
- File path
- App version
- Number of products

---

[p.32]
### 3.6 Folder Structure

```
/MirzaShop
  /Database
  /Images
  /Backup
  /Cache
  /Logs
```

---

### 3.7 Product Images

- Each product must have one main image.
- Images must be stored with appropriate quality.
- If a product is deleted, its image must also be deleted so it does not occupy extra storage.

---

[p.33]
### 3.8 Data Entry Rules

When registering a product:

- The product name must not be empty.
- The price must be a valid number.
- The barcode must not be duplicate.
- If the barcode is duplicate, the program must display an appropriate message.

---

### 3.9 Search

Search must be able to work based on:

- Product name
- Barcode
- Product code

It must display the result in less than one second.

[p.34]
---

### 3.10 Barcode Scan

After scanning:

1. The program reads the barcode.
2. Searches in the database.
3. If the product is found:
   - Photo
   - Name
   - Price
   - Category
   - Description are displayed.
4. If not found:
[p.35]
   - The message «This product has not been registered» is displayed.

---

### 3.11 Deleting Products

To prevent accidental deletion:

- A confirmation message is displayed before deletion.
- In the future, the possibility of adding a "Recycle Bin" for restoring deleted products should be considered.

---

### 3.12 Performance

Performance goals:

- App opens in less than 2 seconds.
- Product page opens almost instantly.
[p.36]
- Fast search even with large data volumes.
- Low memory consumption.

---

Professional suggestion for the final version

I am adding a feature to the program that I think is very useful:

**Price History**

Every time a product's price changes, the previous price is stored in a separate table. This feature lets you see the price-change history of each item without having to manage inventory or sales. If you don't want this feature, it can be disabled in the settings.

---

Great. Now we enter the most important part of the project; the part that makes Mirza Shop not look like an ordinary program, but whose appearance is at the level of professional software.

---

# Mirza Shop
Official Project Design Document
[p.37]
## Chapter Four
### User Interface Design (UI/UX)
Version 1.0

---

### 4.1 Design Philosophy

The design must convey this feeling:

- Professional
- Modern
- Luxurious
- Fast
- Simple
- Uncluttered

The user must learn how to work with the program in less than 5 seconds.

[p.38]
---

### 4.2 Design Style

These styles are to be used:

- Material Design 3
- Glassmorphism
- Fluent Design
- Premium UI
- Modern Minimal UI

---

### 4.3 Default Colors

Background color:
- Matte black (#121212)

Card color:
[p.39]
- Dark gray

Primary color:
- Neon blue

Success color:
- Green

Warning color:
- Orange

Error color:
- Red

The user must be able to change all these colors.

---

### 4.4 Splash Screen (Splash Screen)

- Display the Mirza Shop logo in the center of the page.

Animation:
[p.40]
- The logo appears with a Fade.
- It grows slightly larger.
- At the end it shines with a gentle Glow.
- Then it enters the main page.

---

### 4.5 Main Page

Page components:

- Search bar at the top of the page and always accessible.
- Barcode scan button next to the search bar.
- Product list.
- Floating (+) button for adding a product.
- Three-dot menu at the top right.

---

[p.41]
### 4.6 Product Card

Each card includes:

- Product image
- Product name (large)
- Price (readable and prominent)
- Category
- Barcode

Touching the card opens the details page.

---

### 4.7 Product Details Page

Display:

- Large image
- Name
[p.42]
- Price
- Barcode
- Product code
- Category
- Description

Buttons:

- Edit
- Delete
- Share product information (optional)

---

### 4.8 Add Product Page

Fields:

- Product name
[p.43]
- Price
- Barcode (with scan option)
- Product code
- Category
- Description
- Choose image

The Save button must be enabled only when the required information is complete.

---

### 4.9 Settings Page

The user must be able to:

- Change the primary color
- Change the neon color
- Change the font
- Change the font size
[p.44]
- Change the background image
- Enable dark or light mode

All changes must be applied without needing to close the program.

---

### 4.10 Animations

All pages must have smooth animations:

- Page opening
- Page closing
- Cards appearing
- Showing search results
- Showing messages

Animation duration should be about 200 to 300 milliseconds so the program feels fast.

[p.45]
---

### 4.11 Windows Version Design

The Windows version must look similar to Android, but use more of the screen space:

- Product list on the left side.
- Product details on the right side.
- Search bar at the top of the window.
- Button for connecting to the phone for barcode scanning.

---

### 4.12 User Experience Principles

- All buttons must have a size appropriate for touch.
- Texts must be readable.
- Colors must have sufficient contrast.
- No important operation is done without a confirmation message.
- Error messages must be clear and short.

[p.46]
---

A suggestion that I think makes the program special

Let's add a **Cashier Mode**. In this mode, when the user is at the computer behind the checkout counter, only a simple, large page is displayed so that with each barcode scan, the name, price and photo of the product appear immediately on the page. This mode is very fast and practical for daily use in a store and gives the program a professional look, without turning it into a sales or inventory management system.

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Five
### Software Architecture and Development Standards
Version 1.0

---

[p.47]
### 5.1 Architecture Goal

The goal is for Mirza Shop not to be just a program built for today; rather, it should be able to receive new features in the future without the whole program breaking or being rewritten.

The architecture must:
- Be clean.
- Be extensible.
- Have high speed.
- Be testable.
- Be easy to maintain.

---

### 5.2 Main Architecture

Use:
- Clean Architecture

Divide the program into several layers:
[p.48]
---

**Presentation layer (user interface)**

Responsible for:
- Pages
- Buttons
- Animations
- Displaying information

Includes:
- Screens
- Widgets
- Providers
- UI State

---

[p.49]
**Domain layer (core logic)**

Responsible for:
- Program rules
- Product operations
- Search
- Barcode scanning

Includes:
- Entities
- Use Cases
- Business Logic

---

**Data layer (data)**

Responsible for:
[p.50]
- SQLite database
- Storing information
- Reading information
- Backup

Includes:
- Database
- Models
- Repositories
- Local Sources

---

### 5.3 Program State Management

Use:
- Riverpod or BLoC

[p.51]
For managing:
- Products
- Settings
- App theme
- Search
- Phone–Windows connection

---

### 5.4 Project Structure

Suggested structure:

```
/MirzaShop
  /lib
    /core
      ├── constants
      ├── theme
      ├── routes
[p.52]
      ├── utils
    /features
      /products
        ├── data
        ├── domain
        ├── presentation
      /scanner
        ├── barcode_service
        ├── scanner_screen
      /settings
        ├── theme_settings
        ├── preferences
      /connection
        ├── wifi_service
        ├── socket_service
    /database
    /shared_widgets
    main.dart
```

---

[p.53]
### 5.5 Theme Management System

A professional system for the app's appearance must be built.

The user must be able to:
- Change the primary color.
- Change the neon color.
- Change the card color.
- Choose a background.

All parts of the program must use a single Theme Manager.

---

### 5.6 Phone and Computer Connection System

Connection architecture:

Phone:
- Camera
[p.54]
- Barcode scan
- Send information

Computer:
- Receive information
- Display product

Connection:
- Wi-Fi Local Network
- Without internet

Suggested protocol:
- WebSocket or Local Socket

---

### 5.7 Error Management

[p.55]
All errors must be handled.

Example:
If:
- The camera did not have permission.
- The database had a problem.
- The connection was lost.

The program must not close.
It must display an appropriate message.

---

### 5.8 Security

User information:
- Stored only on the device.
- Not sent without permission.
- Backup files must be protected.

[p.56]
---

### 5.9 Software Testing

Before release, the following must be tested:
- Add product
- Edit product
- Delete product
- Search
- Barcode scan
- Changing settings
- Backup
- Restore
- Phone and computer connection

[p.57]
---

### 5.10 Quality Standard

The code must:
- Be readable.
- Have comments/explanations.
- Be modular (sectioned).
- Have no code duplication.
- Be easy to change.

---

### 5.11 Ready for the Future

The architecture must allow these features to be added:
- Multiple stores
- Multiple users
[p.58]
- Cloud synchronization
- Online version
- Advanced reports
- Barcode label printing
- Connection to a barcode reader device

Without the main version breaking.

---

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Six
### Barcode Scanning System, Smart Search and Mobile–Computer Connection
[p.59]
Version 1.0

---

### 6.1 Barcode Scanning System Goal

The goal of this section is that the user can find product information in the fastest possible way.

Workflow:
1. The user opens the phone's camera.
2. Scans the product barcode.
3. The program recognizes the barcode.
4. Searches in the database.
5. Displays the product information.

The time to display the result must be very short.

[p.60]
---

### 6.2 Barcode Scan Page

Page design:
- Display the camera image
- A beautiful scan frame in the middle of the page
- Neon scan-line animation
- Flashlight button
- Back button

The page appearance must be consistent with the app's main theme.

---

### 6.3 Registering a Product with a Barcode

When adding a product:

Options:
[p.61]
- First method:
  - The user enters the barcode manually.
- Second method:
  - The user scans with the camera.
  - After scanning:
    - The barcode is automatically placed into the form.

---

### 6.4 Search After Scan

After scanning:

The program checks:
- Does this barcode exist?

If it exists:
Display:
- Product image
[p.62]
- Name
- Price
- Category
- Description

If it does not exist:
Display:
- «This product has not been registered yet»
- and a button:
  - «Register new product»
is displayed.

---

### 6.5 Smart Search

Search must not be limited to the exact word.

[p.63]
For example:

Registered:
- «Coca-Cola family-size drink» (نوشابه کوکاکولا خانواده)

The user writes:
- «Coca» (کوکا)

It is still found.

Features:
- Partial search of the name
- Removing extra spaces
- Automatic suggestion
- Showing recent searches

---

### 6.6 Quick Store Mode

A mode specifically for daily use:

[p.64]
**Quick Scan Mode**

In this mode:
- The camera opens quickly.
- Consecutive scans are possible.
- After each scan, product information is displayed.
- There is no need to navigate between pages.

This mode is designed for shops where speed matters.

---

### 6.7 Phone and Computer Connection

Goal:
- Use the phone as a wireless barcode scanner.

---

Connection workflow:

[p.65]
1. The Windows program opens.
2. The «Connect phone» option is selected.
3. A connection code is displayed.
4. The phone scans it.
5. The connection is established.

---

### 6.8 Behavior After Connection

When the phone scans a barcode:

The phone sends:
- The barcode number

[p.66]
The computer:
- Searches in the database
- Displays the product information

---

### 6.9 Display on the Computer

The computer screen includes:
- Large product image
- Large name
- Large price
- Category
- Description

The design must be suitable for viewing from a distance of several meters.

[p.67]
---

### 6.10 Disconnection Management

If the connection is lost:

The program:
- Displays a clear message.
- Attempts to reconnect.
- Saved information is not lost.

---

### 6.11 Speed Optimization

For the fastest performance:
- Barcode search is done with an Index.
- Unnecessary information is not loaded when scanning.
- Images are displayed with Lazy Loading.

[p.68]
---

### 6.12 Ready for Future Development

The scanning system must be designed so that later the following can be added:
- Multiple phones simultaneously
- Multiple computers
- USB barcode reader
- Label printer
- Cloud system

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Seven
[p.69]
### Backup, Data Recovery and Data Security
Version 1.0

---

### 7.1 Backup System Goal

Product information is very important for the store, so the program must have a reliable system for preserving information.

Goal:
- Preventing loss of information
- Transferring information to another device
- Fast restoration of information

---

### 7.2 Manual Backup

From inside the settings the user must be able to:

[p.70]
Select the option:
- «Create backup»

The program saves:
- Products
- Categories
- Appearance settings
- Product image paths

---

### 7.3 Backup Storage Location

Possibility of saving to:
- Phone storage
- Computer
- External storage
[p.71]
- A user-chosen location

must exist.

---

### 7.4 Data Restore

The user must be able to:
- Select a backup file.

Before restoring, the program:
- Displays a confirmation message:
  - «Current information will be replaced. Do you continue?»

After confirmation:
- The information is restored.

---

### 7.5 Transfer Between Devices

[p.72]
The user must be able to:
- Transfer the information of an old phone to a new phone.

Workflow:
- Take a backup on the first device
- Transfer the file
- Restore on the second device

---

### 7.6 Information Security

Product information:
- Must not be sent without the user's permission.
- Stored only on the device.
- Access by other programs must be restricted.

---

[p.73]
### 7.7 App Lock (optional)

In the settings, the possibility of enabling:
- Password
- PIN code
- Fingerprint

must exist.

The user must be able to choose:
- Whether the lock is activated when the program opens or not.

---

### 7.8 File Management

The program must manage its files in an orderly way:
- Product images
- Backup files
[p.74]
- Temporary files

Extra files must be cleaned up so that storage is not filled needlessly.

---

### 7.9 Error Recovery

If a problem occurs:

For example:
- The file is corrupt.
- The backup is incomplete.

The program must not close.
It must show an appropriate message:
- «Restore failed. The file is not valid.»

---

### 7.10 Operation History

[p.75]
In future versions, the possibility of adding:
- Last changes
- Product edit time
- Last backup

should be considered.

---

### 7.11 Final Quality of This Section

The backup system must:
- Be simple for an ordinary user.
- Be reliable.
- Be fast.
- Work without extra complexity.

We continue.

[p.76]
---

# Mirza Shop
Official Project Design Document
## Chapter Eight
### Advanced User Experience, Effects and Professional Features
Version 1.0

---

### 8.1 Goal of This Chapter

The goal of this section is that working with Mirza Shop is not just doing a simple task; rather the user feels they are working with professional, high-quality software.

---

### 8.2 Product Display Modes

The user must be able to choose:

**List mode**
[p.77]
Display products as a list:
- Small image
- Name
- Price
- Category

Suitable for fast searching.

---

**Grid card mode**
Display products as cards:
- Larger image
- Product name
- Price

Suitable for stores that have many image-based products.

[p.78]
---

### 8.3 User Interface Effects

Use:
- Card entrance animation
- Button touch effect
- Smooth movement between pages
- Light effect on neon elements
- Professional Loading

No page should be dry and motionless.

---

### 8.4 Program Messages

Messages must be beautiful and clear.

Example:
[p.79]
Successful save:
- «Product saved successfully ✓»

Delete:
- «Are you sure you want to delete this product?»

Error:
- «A problem occurred. Please try again.»

---

### 8.5 Quick Shortcuts

For more speed:
- Long-press on product → show options
- Swipe product left or right → quick operations
- Scan button always accessible

---

[p.80]
### 8.6 Professional Store Mode

A mode specific to the shop:

**Store Mode**

Features:
- Larger buttons
- Large price display
- Quick access to scanning
- Suitable for long-term use

---

### 8.7 Full Appearance Personalization

The user must be able to:
- Choose a ready-made theme.
- Build their own theme.
- Change the neon color.
[p.81]
- Change the card color.
- Set a background image.

Sample themes:
- Neon Blue
- Cyber Dark
- Glass Black
- Purple Night
- Emerald

---

### 8.8 About Page

Includes:
- Mirza Shop logo
- App version
[p.82]
- Short description
- Developer information
- Terms of use

---

### 8.9 User Experience Optimization

The program must:
- Reduce the number of clicks.
- Make frequent tasks faster.
- Always keep important information in front of the eyes.

---

### 8.10 Future Features

The design must be such that later the following can be added:
[p.83]
- Price label printing
- QR Code reading
- Importing products from Excel
- Multiple languages
- Multiple users
- Online synchronization

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Nine
### User Flow (User Flow) and Usage Scenarios
Version 1.0

[p.84]
---

### 9.1 Goal of This Chapter

In this section we specify exactly how the user works with the program.

Goal:
- The simplest user experience
- The fewest touches
- The highest speed in daily work

---

### 9.2 Scenario One: First Run of the Program

The user opens the program.

Steps:
1. Display the Mirza Shop logo
2. Start the animation
[p.85]
3. Enter the main page
4. Show a short guide (optional)

Guide:
- How do we add a product?
- How do we scan a barcode?
- How do we change settings?

---

### 9.3 Scenario Two: Registering a New Product

The user:
1. Presses the (+) button.
2. The add product page opens.
[p.86]
3. Enters the product name.
4. Enters the price.
5. Scans the barcode.
6. Selects the category.
7. Adds the product image.
8. Presses the save button.

Result:
- The product is immediately displayed in the list.

---

### 9.4 Scenario Three: Finding a Product

[p.87]
The user has two methods:

First method: Search
1. Taps the Search Bar.
2. Enters the product name.
3. The result is displayed instantly.

---

Second method: Barcode scan
1. Presses the scan button.
2. The camera opens.
3. The barcode is read.
4. The product information is displayed.

[p.88]
---

### 9.5 Scenario Four: Editing a Product

The user:
1. Holds (long-presses) on the product.
2. Selects the edit option.
3. Changes the information.
4. Saves.

The new information is registered immediately.

---

### 9.6 Scenario Five: Changing the App's Appearance

[p.89]
The user:
1. Enters the three-dot menu.
2. Opens Settings.
3. Selects the Appearance section.
4. Changes the color, font or background.

Result:
- The app's appearance changes without closing.

---

### 9.7 Scenario Six: Using with a Computer

The user:
1. Opens the Windows version.
[p.90]
2. Selects the connect-phone option.
3. Connects the phone.
4. Scans the barcode with the phone.

Result:
- The product information is displayed on the computer.

---

### 9.8 Scenario Seven: Transferring Information

The user:
1. Enters Settings.
2. Takes a backup.
3. Saves the file.
[p.91]
4. Restores on the new device.

---

### 9.9 User Experience Principles

In all stages:
- The user must not get confused.
- Messages must be clear.
- Important operations must get confirmation.
- Speed must always be the priority.

---

### 9.10 Final Goal of the User Flow

The user must be able to:
[p.92]
- From opening the program to finding a product,
- reach the result in a few seconds.

---

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Ten
### Smart Product System and Advanced Search
Version 1.0

---

### 10.1 Goal of This Chapter

The goal of this section is that finding a product in Mirza Shop be faster and smarter than a simple list.
[p.93]
To find an item, the user should not have to search among hundreds or thousands of products; the program must help reach the result quickly.

---

### 10.2 Fast Search Engine

Search must:
- Be instantaneous.
- Be done without delay.
- Give results with the least typing.

Search capability based on:
- Product name
- Barcode
- Product code
- Category

[p.94]
---

### 10.3 Smart Typo-Tolerant Search

The program must be able to detect small mistakes.

Example:
Registered:
- «Coca-Cola drink» (نوشابه کوکاکولا)

The user writes:
- «کوکا کلا» (Coca Cola, misspelled)
or:
- «نوشب کوکا» (truncated "drink Coca")

The program must be able to suggest the close result.

---

### 10.4 Suggestions While Typing

When the user types in the Search Bar:
[p.95]
The program shows suggestions.

For example:
The user writes:
- «شک» ("Sh-k")

Suggestions:
- Dark chocolate (شکلات تلخ)
- Milk chocolate (شکلات شیری)
- Sugar (شکر)

---

### 10.5 Product Filter

Ability to filter:
Based on:
- Category
- Price range
[p.96]
- Newest products
- Products that have an image

---

### 10.6 Product Sorting

The user must be able to sort:
- A to Z (Alef to Ye)
- Z to A (Ye to Alef)
- Cheapest
- Most expensive
- Newest registered

---

### 10.7 Favorite Products (optional)

[p.97]
The program must be able to show the products that are opened most often in a separate section.

For example:
- «Frequently used products»

For faster access.

---

### 10.8 Recent Searches

The program must save the user's recent searches.

For example:
- Milk
- Soft drink
- Chips

So that they are found faster next time.

---

[p.98]
### 10.9 Fast Result Display

The search result must include:
- Image
- Product name
- Price
- Barcode

When touching the result:
- The details page opens.

---

### 10.10 Optimization for High Volume

Even if the store has:
- 10 thousand products
- 50 thousand products
[p.99]
- 100 thousand products

Search must remain smooth.

Use:
- Database Index
- Optimized search
- Incremental (staged) loading of data

---

### 10.11 Future Development Capability

The search engine design must be such that in the future the following can be added:
- Voice search
- Search by product photo
- AI suggestions
- Automatic category detection

[p.100]
---

Result of Chapter Ten

After implementing this chapter, Mirza Shop is not just a digital notebook of products; it becomes a fast tool for finding goods in the store.

---

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Eleven
### Windows Version, Cashier Mode and Multi-Device Connection
Version 1.0

---

[p.101]
### 11.1 Goal of This Chapter

The goal of this section is to build a professional experience for use alongside the computer.

Mirza Shop must not be only a mobile program; it must also be usable quickly and easily in the store environment with a computer.

---

### 11.2 Windows Version

The Windows version must:
- Have the same appearance as the mobile version.
- Use the large space of the screen.
- Have high speed.
- Be comfortable with mouse and keyboard.

---

### 11.3 Windows Main Page

[p.102]
Suggested design:

Left side:
- Product list

Middle:
- Search and categories

Right side:
- Product details display

---

### 11.4 Cashier Mode (Cashier Mode)

A dedicated mode for daily store use.

Features:
- Simple and fast page
- Large price display
- Large product name display
[p.103]
- Quick scan button
- Suitable for use behind the counter

Goal:
- Product information is displayed in just a few seconds.

---

### 11.5 Connecting Phone to Computer

Goal:
- Use the phone as a barcode scanner.

Connection workflow:
1. The user selects the «Connect phone» option in Windows.
2. The program displays a connection code.
3. The phone scans the code.
[p.104]
4. The connection is established.

---

### 11.6 Connection Method

Connection via:
- Internal Wi-Fi
- The store's local network
- Without needing the internet.

Advantages:
- High speed
- More security
- Zero cost

---

[p.105]
### 11.7 Behavior When Scanning

When the phone scans a barcode:

The phone sends:
- The barcode number

The computer:
1. Receives the barcode.
2. Searches the database.
3. Displays the product information.

---

### 11.8 Displaying the Result on the Computer

Information:
[p.106]
- Large product photo
- Product name
- Large, readable price
- Category
- Description

is displayed.

---

### 11.9 Multi-Device Connection

The architecture must be ready for:
- Multiple connected phones
- Multiple computers
- Multiple users

in future versions.

[p.107]
---

### 11.10 Disconnection Management

If the phone is disconnected:

Display:
- «Connection lost»

Options:
- Reconnect
- Check network
- Exit

---

### 11.11 Windows Keyboard Shortcuts

Support for:
- Ctrl + F → Search
[p.108]
- F2 → Edit product
- F3 → Barcode scan
- Delete → Delete with confirmation

---

### 11.12 Design for the Future

The Windows version must be ready for:
- Display on a second customer monitor
- Label printing
- USB barcode reader connection
- Connection of peripheral devices

---

Result of Chapter Eleven

[p.109]
After implementing this chapter, Mirza Shop can be used in a real store like a professional product-information display system; the phone becomes a scanner and the computer displays the information quickly.

---

In Chapter Twelve we go to: the advanced settings system, building a custom theme, neon colors, font, background and full personalization of the program.

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Twelve
### Advanced Settings System and Full Personalization
Version 1.0

---

### 12.1 Goal of This Chapter

The goal of this section is that every store can change the appearance of Mirza Shop to its own taste.
[p.110]
The program must not have a fixed appearance; it must be customizable.

---

### 12.2 Entering Settings

Entry path:
- Main page → Three-dot menu → Settings

Settings page design:
- Categorized
- Simple
- Beautiful
- Understandable

---

### 12.3 Appearance Section (Appearance)

Features:
[p.111]
**Change theme**

Options:
- Dark
- Light
- Automatic

---

**App primary color**

The user must be able to choose:
- Neon blue
- Neon green
- Purple
- Red
- Custom color

[p.112]
---

**Neon color**

Changeable for:
- Buttons
- Borders
- Effects
- Icons

---

### 12.4 Changing the Background

The user must be able to:
- Choose a plain color.
- Choose an image from the gallery.
- Adjust the image transparency (opacity).
[p.113]
The background image must not reduce readability.

---

### 12.5 Font and Texts

Features:
- Choosing a Persian font
- Changing text size
- Changing text weight (thickness)

For example:
- Small
- Medium
- Large

---

[p.114]
### 12.6 Building a Custom Theme

The user must be able to save a theme.

Example:
- «My store theme»

Includes:
- Colors
- Font
- Background

---

### 12.7 Visual Effects

Ability to enable or disable:
- Animations
[p.115]
- Neon light effect
- Card movement
- Button vibration (haptics)

For weak devices.

---

### 12.8 Product Display Settings

The user must be able to choose:

Display:
- List
- Large card
- Small card

Also:
- Show image on/off
[p.116]
- Show barcode on/off

---

### 12.9 Scanner Settings

Options:
- Quick camera opening
- Flashlight enabled
- Consecutive scanning
- Scan sound
- Vibration on success

---

### 12.10 Sound and Notification Settings

Features:
- Enable scan success sound
[p.117]
- Mute sound
- Adjust notification intensity

---

### 12.11 Language Settings (for the future)

Structure ready for:
- Persian
- English
- Other languages

---

### 12.12 Advanced Settings

Includes:
- Clear cache
[p.118]
- File management
- Database information
- Used size (storage)
- App version

---

Result of Chapter Twelve

After this chapter, Mirza Shop is not just a fixed program; every store can build its own special appearance and have a different experience.

---

In Chapter Thirteen we go to: security, speed optimization, error handling, and methods that make the program stable, fast and reliable.

We continue.

---

# Mirza Shop
[p.119]
Official Project Design Document
## Chapter Thirteen
### Security, Optimization and System Stability
Version 1.0

---

### 13.1 Goal of This Chapter

The goal of this section is that Mirza Shop, in long-term use:
- Remains fast.
- Preserves information.
- Encounters fewer errors.
- Performs well on different devices.

---

### 13.2 Error Management (Error Handling)

[p.120]
The program must not close because of a small error.
All errors must be controlled.

Example:
If:
- The camera did not have access permission.
- The database did not open.
- The image file had been deleted.
- The phone connection was lost.

The program must:
1. Detect the error.
2. Show a clear message.
3. Allow work to continue.

[p.121]
---

### 13.3 Error Reporting System (Logging)

The program must be able to record important errors.

Recorded information:
- Error time
- Problematic section
- Error type

This information is used to fix problems in the future.

---

### 13.4 Database Optimization

For high speed:
- Create an Index on barcode
- Create an Index on product name
[p.122]
- Optimized search
- Prevent extra queries

---

### 13.5 Memory Management

The program must:
- Load images optimally.
- Clean up extra files.
- Not consume memory without reason.

---

### 13.6 Image Optimization

Product images:
- Are compressed before saving.
- Have appropriate quality.
[p.123]
- Do not create a large size.

Goal:
- Preserve quality + high speed

---

### 13.7 Local Information Security

Information:
- Is stored only in the program's internal storage.
- Unauthorized access is restricted.
- For sensitive files:
  - The possibility of encryption should be considered.

---

### 13.8 Preventing Accidental Deletion

[p.124]
For important operations:
Like deleting a product or clearing information:
- A confirmation message is displayed.

Example:
- «Are you sure? This operation is irreversible.»

---

### 13.9 Performance on Different Devices

The program must have appropriate performance on:
- Weak phones
- Medium phones
- Strong phones
- Laptops

[p.125]
---

### 13.10 Full Offline Mode

All main features must work without the internet:
- Product registration
- Search
- Barcode scan
- Viewing information
- Settings

---

### 13.11 Preparation for Updates

The structure of the program must be such that:
- In new versions:
  - User information is not deleted.
  - The database is upgradeable.
[p.126]
  - New features are added.

---

### 13.12 Stress Test (Stress Test)

The program must be tested with:
- Thousands of products
- Many images
- Consecutive searches
- Consecutive scans

To make sure the speed is maintained.

---

Result of Chapter Thirteen

After implementing this chapter, Mirza Shop is not just a beautiful program; it will be stable and reliable software for real use in a store.

[p.127]
---

In Chapter Fourteen we go to: final testing, quality control (QA), release preparation and the checklist before delivering the final version of Mirza Shop.

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Fourteen
### Final Testing, Quality Control and Release Preparation
Version 1.0

---

### 14.1 Goal of This Chapter

Before releasing Mirza Shop we must make sure the program:
[p.128]
- Is stable.
- Is fast.
- Works without errors.
- Has a good user experience.
- Is ready for real use in a store.

---

### 14.2 User Interface Test (UI Test)

To be checked:
- All pages are displayed correctly.
- Buttons work correctly.
- Colors and themes are applied correctly.
- Animations are smooth.
- Texts do not get jumbled/overlap.

[p.129]
---

### 14.3 Products Test

Test cases:
- ✔ Creating a new product
- ✔ Editing a product
- ✔ Deleting a product
- ✔ Displaying details
- ✔ Adding an image
- ✔ Changing category

---

### 14.4 Barcode Test

Checking:
- Scanning a healthy barcode
- Duplicate barcode
[p.130]
- Unregistered barcode
- Barcode recognition speed
- Scanning in low light

---

### 14.5 Search Test

Checking:
- Full-name search
- Partial-name search
- Typo search
- Barcode search
- Product code search

[p.131]
---

### 14.6 Database Test

Checking:
- Correct saving of information
- Correct deletion of information
- Restoring information
- Speed with a large number of products

---

### 14.7 Phone and Computer Connection Test

Checking:
- Initial connection
- Sending barcode
- Fast display of the result
- Network disconnection and reconnection
- Reconnecting

[p.132]
---

### 14.8 Settings Test

Checking:
- Changing color
- Changing font
- Changing background
- Changing dark and light mode

---

### 14.9 Devices Test

The program must be tested on:
- Android
  - Small screen
[p.133]
  - Large screen
  - Different Android versions
- Windows
  - Laptop
  - Desktop computer
  - Different resolutions

---

### 14.10 Speed Test

Goals:
- Fast app opening
- Instant search
- Fast scanning
[p.134]
- Smooth movement between pages

---

### 14.11 Security Test

Checking:
- Data files
- Backup
- Restore
- Permissions

---

### 14.12 Release Preparation

Before release:
- Creating the final icon
- Creating the introduction page
[p.135]
- Setting the app version
- Removing test code
- Optimizing the app size

---

### 14.13 Final Checklist

Before delivery:
- ☑ The program installs
- ☑ The program works without internet
- ☑ Products are saved
- ☑ Barcode works correctly
- ☑ Search is fast
- ☑ Settings are saved
- ☑ Backup works
- ☑ Windows version runs
- ☑ Phone connection has been tested
- ☑ There is no important error

---

[p.136]
Result of Chapter Fourteen

After this stage, Mirza Shop will be ready to enter the release stage and real use.

---

In Chapter Fifteen we reach the last and most important part:

**Final Prompt for Building Mirza Shop**

That is, turning all these 14 chapters into one very powerful instruction for an AI programmer so it can implement the project with the highest quality.

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Fifteen
### Final Prompt for Building Mirza Shop
Version 1.0

[p.137]
---

**Main instruction for building the program**

You are a complete software development team including:
- Senior software architect
- Professional Flutter programmer
- UI/UX designer
- Database specialist
- Software test engineer

Your task is to build a professional program named:

**Mirza Shop (میرزا شاپ)**

This program must be real software — stable, fast and usable in a store; not a test sample.

---

**Program goal**

[p.138]
Build an offline system for:
- Registering products
- Storing prices
- Fast product search
- Barcode scanning
- Displaying product information

This program is not an inventory system.

It must not include:
- Inventory quantity
- Goods in and out
- Accounting
- Sales
- Warehousing

[p.139]
---

**Platforms**

The program must be built for:
- Android
- Windows

with one shared Flutter codebase.

---

**Technologies**

Use:
- Flutter
- Dart
- SQLite
[p.140]
- Clean Architecture
- Riverpod or BLoC
- Material Design 3

---

**Visual design**

The program must have:
- Very high-quality graphics
- Modern design
- Glassmorphism effect
- Matte black theme
- Neon colors
- Smooth animations
- Professional user interface
[p.141]

The program's appearance must be similar to modern commercial software.

---

**Main features**

**Product management**

Each product must have:
- Name
- Price
- Barcode
- Product code
- Category
- Description
- Image

[p.142]
---

**Barcode scan**

With the phone camera:
- The barcode is read.
- The product is found.
- Name, price and image are displayed.

If the product doesn't exist:
- The option to register a new product is displayed.

---

**Smart search**

Search by:
- Name
- Barcode
[p.143]
- Product code

It must have:
- Suggestions while typing
- Fast search
- Typo tolerance

---

**Categories**

Including:
- Food
- Beverages
- Dairy
[p.144]
- Snacks (tanaqolat)
- Stationery
- Detergents
- Hygiene
- Cosmetics
- Canned goods
- Dried fruits & nuts
- Spices
- Tea
- Coffee
- Other

and the ability to create a new category.

---

[p.145]
**Personalization**

The user must be able to change:
- App color
- Neon color
- Background
- Font
- Text size
- Light and dark theme

---

**Windows version**

It must have:
- Cashier mode
- Large price display
[p.146]
- Fast search
- Connection to the phone

---

**Phone and computer connection**

The phone must be able to:
- Scan the barcode.
- Send the information to the computer.

Connection:
- Internal Wi-Fi
- Without internet

---

[p.147]
**Database**

SQLite is to be used.

It must be:
- Fast
- Secure
- Extensible

It must be able to work with tens of thousands of products.

---

**Code quality**

The code must be:
- Clean
[p.148]
- Standard
- Modular
- Extensible
- Have the necessary comments/explanations

---

**Testing**

Before delivery:
All parts must be tested:
- Product
- Barcode
- Search
- Settings
- Backup
[p.149]
- Phone and Windows connection

---

**Expected final output**

A complete project:
- Runnable
- Professional
- Beautiful
- Fast
- Without fundamental bugs
- Ready for future development

---

**End of the main prompt**

[p.150]
---

With this chapter, the main design document of Mirza Shop is complete.

But so that the project is truly at the level of a commercial product, I also suggest an extra chapter:

Chapter Sixteen: Future Roadmap of Mirza Shop (Versions 2 and 3)

which specifies what capabilities are added after the first version so the program becomes a bigger product.

We continue.

---

# Mirza Shop
Official Project Design Document
## Chapter Sixteen
### Future Roadmap and Development of Later Versions
Version 1.0

---

### 16.1 Goal of This Chapter

[p.151]
The goal of this chapter is to specify the growth path of Mirza Shop after the release of the first version.

The program must be built from the beginning in such a way that new features can be added in the future without breaking the main version.

---

**Version 1.0 — Main version (Current Version)**

Basic features:
- ✔ Product registration
- ✔ Price storage
- ✔ Product image storage
- ✔ Product categorization
- ✔ Fast search
- ✔ Barcode scanning with camera
- ✔ Completely offline operation
- ✔ Android version
- ✔ Windows version
- ✔ Phone-to-computer connection
- ✔ Appearance personalization

---

**Version 2.0 — More professional features**

[p.152]
### 16.2 Importing Products from File

Ability to import products from:
- Excel
- CSV

For example, a store can import thousands of products at once.

---

### 16.3 Exporting Information

Ability to export a file:
- Excel
- PDF
- CSV

for products.

[p.153]
---

### 16.4 Barcode Label Printing

Ability to:
- Design a product label
- Print price
- Print barcode

---

### 16.5 Connection to External Barcode Reader

Support for:
- USB barcode reader
- Bluetooth barcode reader

---

### 16.6 Multiple Stores

[p.154]
The user can define several stores.

For example:
- Store number 1
- Store number 2

Each having separate information.

---

**Version 3.0 — Smart features**

### 16.7 Voice Search

The user says:
- «Coca drink» (نوشابه کوکا)

The program finds the product.

---

### 16.8 Product Image Recognition

[p.155]
The user enters a photo of a product.
The program can help find it.

---

### 16.9 Smart Suggestion

The program can:
- Show frequently used products.
- Suggest a category.
- Increase work speed.

---

**Version 4.0 — Cloud features**
(If the user needs it)

### 16.10 Online Synchronization

Ability:
[p.156]
- Cloud storage
- Synchronizing several devices
- Logging in from several systems

---

### 16.11 User Account

Ability:
- Manager
- Employee
- Access level

---

**Version 5.0 — Becoming a store platform**

Possible features:
[p.157]
- Multi-branch management
- Advanced reports
- Management dashboard
- Connection to other systems

---

### 16.12 Principles of Future Development

Each new feature must:
- Be fast.
- Be simple.
- Not break the program's appearance.
- Be compatible with previous versions.

---

Result of Chapter Sixteen

[p.158]
Mirza Shop is not just a simple program for storing products; from the beginning it is designed so that it can grow in the future and become professional store software.

---

With this chapter, the design document is complete.

The next step we can do is this:

Chapter Seventeen: Precise design of the program's appearance (layout of each page, position of each button, colors, sizes and animation style)

This chapter is more like a map that a UI designer uses before building the program.

**Certainly. We continue and add new chapters so that the Mirza Shop document becomes more complete.**

# Mirza Shop
**Official Project Design Document**
## Chapter Seventeen
### Precise Design of Pages and User Interface Structure (UI Blueprint)
**Version 1.1**

[p.159]
### 17.1 Chapter Goal

In this chapter it is specified exactly what components each page of the program has, so that the designer and programmer know what must be built.

### 17.2 Main Page (Home Dashboard)

Components:
- Mirza Shop logo
- Search bar at the top of the page
- Barcode scan button next to search
- List or product cards
- Add product button (+)
- Three-dot settings menu

### 17.3 Products Page

[p.160]
Features:
- Show all products
- Change display mode:
  - List
  - Grid card
- Each product shows:
  - Photo
  - Name
  - Price
  - Barcode

### 17.4 Categories Page

Display categories:
[p.161]
- Food
- Beverages
- Dairy
- Stationery
- Hygiene
- Other

Features:
- Create new category
- Rename category
- Delete category

### 17.5 Scan Page

Design:
- Live camera image
[p.162]
- Neon scan frame
- Moving scan line
- Flashlight button

### 17.6 Settings Page

Sections:
- App appearance
- Scanner
- Backup
- Security
- App information

Result of Chapter Seventeen

[p.163]
This chapter turns the mental design of Mirza Shop into a buildable map for the design and programming team.

# Mirza Shop
## Chapter Eighteen
### Professional Database Design and Information Structure

### 18.1 Goal

Building a fast and extensible database for storing product information.

### 18.2 Products Table (Products)

Information:
- Product ID
- Product name
- Price
- Barcode
[p.164]
- Product code
- Category
- Image
- Description
- Registration date
- Edit date

### 18.3 Categories Table (Categories)

Includes:
- Category ID
- Category name
- Category icon
- Category color

[p.165]
### 18.4 Settings Table (Settings)

Stores:
- App color
- Theme
- Font
- Scan settings
- Display settings

### 18.5 Change History Table

For the future:
- Changed product
- Change time
- Operation type

[p.166]
### 18.6 Database Principles

It must:
- Be fast.
- Tolerate high volume.
- Have no duplicate information.
- Be transferable.

# Mirza Shop
## Chapter Nineteen
### Design of the AI System and Future Smart Features

### 19.1 Goal

Adding smart capabilities without complicating the user's work.

[p.167]
### 19.2 Automatic Suggestion

The program must be able to:
- Show the most frequent products.
- Suggest a category.
- Make search faster.

### 19.3 Category Detection

When registering a product:
For example the user writes:
- «Low-fat milk» (شیر کم‌چرب)

The program suggests:
- Category: Dairy

[p.168]
### 19.4 Voice Search

The user says:
- «Price of such-and-such chips»

The program finds the product.

### 19.5 Image Search

The user enters a photo of the product.
The program helps find the product.

# Mirza Shop
## Chapter Twenty
### Project Build and Management Guide

### 20.1 Development Stages

[p.169]
Stage one:
- Building the core of the program:
  - Database
  - Products
  - Search

Stage two:
- Adding:
  - Barcode
  - Images
  - Settings

Stage three:
- Building:
  - Windows version
  - Phone connection

[p.170]
Stage four:
- Testing and release

### 20.2 Version Management

Versions:
- Mirza Shop 1.0 → Base version
- Mirza Shop 2.0 → Professional features
- Mirza Shop 3.0 → Smart features

### 20.3 Project Delivery Standard

The final project must include:
- Source code
- Installation file
[p.171]
- Documentation
- Sample backup
- Usage guide

---

With these four new chapters, the Mirza Shop document has become closer to a complete software product design document, starting from an idea.

Next chapters that can be added:
- Chapter 21: Brand design, logo and visual identity of Mirza Shop
- Chapter 22: Revenue model and commercial version of the program
- Chapter 23: Final checklist for building from scratch to release

We continue.

# Mirza Shop
Official Project Design Document
[p.172]
## Chapter Twenty-One
### Brand Design, Logo and Visual Identity
**Version 1.1**

### 21.1 Goal of This Chapter

Mirza Shop is not just a program; it must have a recognizable brand.

The visual identity must convey the feeling of:
- Trust
- Speed
- Technology
- Professionalism
- High quality

[p.173]
### 21.2 Brand Name

Name:
- **Mirza Shop**

Name characteristics:
- Short
- Memorable
- Suitable for a store
- Extensible for future versions

### 21.3 Logo Design

The logo must:
- Be simple.
- Be seen clearly at small size.
- Be suitable for mobile and computer.

[p.174]
Suggested idea:

Combination:
- Letter M
- Barcode symbol
- Technology feel

### 21.4 Brand Color

Main color:
- Matte black + neon

Suggested combinations:
- **Cyber Blue**: Black + neon blue
- **Neon Purple**: Black + neon purple
[p.175]
- **Emerald Tech**: Black + neon green

The user can change the color inside the program, but the main identity is preserved.

### 21.5 App Icon Design

The icon must:
- Be simple
- Be recognizable
- Be suitable for app stores

Sample idea:
- A shining M inside a modern frame with barcode lines.

### 21.6 App Start Page

[p.176]
Splash Screen:

Display:
- Mirza Shop

With:
- Light effect
- Smooth movement
- Luxurious look

### 21.7 Style of Images Inside the App

Images must:
- Be of high quality.
- Have a clean background.
- Be consistent with the product cards.

[p.177]
### 21.8 Brand Voice

App tone:
- Simple
- Professional
- Friendly

Example messages:
- «Product saved successfully»
- «Barcode recognized»

Result of Chapter Twenty-One

Mirza Shop must be designed so that when the user opens the program, they get the feeling of professional, store-specific software.

# Mirza Shop
[p.178]
## Chapter Twenty-Two
### Commercial Model and Professional Version of the Program

### 22.1 Goal

Examining how Mirza Shop can become a commercial product in the future.

### 22.2 Free Version

Features:
- Product registration
- Search
- Barcode scanning
- Basic personalization

### 22.3 Professional Version (Pro)

[p.179]
More features:
- More products
- Advanced backup
- Multi-device connection
- More personalization features
- Professional reports

### 22.4 Store Version

For large shops:
- Multiple computers
- Multiple users
- Access management
- Management features

[p.180]
### 22.5 Selling Side Services

Future:
- Designing a custom theme for stores
- Support
- Installation and setup
- Customization

### 22.6 Important Principle

Different versions must not cause complexity for the ordinary user.
The simple user must have the same easy experience.

Next we go to:
Chapter Twenty-Three
[p.181]
The complete checklist for building Mirza Shop from idea to final release.

We continue.

# Mirza Shop
Official Project Design Document
## Chapter Twenty-Three
### Complete Build Checklist From Idea to Final Release
**Version 1.1**

### 23.1 Goal of This Chapter

This chapter specifies the complete build path of Mirza Shop; from the first line of code until it is ready for real use in the store.

Stage one: Project preparation

### 23.2 Defining Requirements

Before starting the build:
[p.182]
To be checked:
- ✔ The program's goal is specified.
- ✔ The main features have been specified.
- ✔ The extra features have been separated.
- ✔ The database design is specified.
- ✔ The program's appearance has been specified.

Stage two: Building the core of the program

### 23.3 Creating the Project

Build:
- Flutter project
- Setting up the file structure
- Connecting the database
- Creating the main architecture

[p.183]
### 23.4 Building the Products Section

Implementation:
- Add product
- Display products
- Edit
- Delete
- Save information

Stage three: Main features

### 23.5 Adding Search

Build:
- Search Bar
- Fast search
- Filters
[p.184]
- Suggestions

### 23.6 Adding Barcode

Implementation:
- Camera access
- Barcode recognition
- Product search
- Displaying the result

### 23.7 Adding Images

Features:
- Choosing an image
- Saving the image
- Displaying the image
[p.185]
- Managing image size

Stage four: Professional design

### 23.8 Building the Final User Interface

Includes:
- Colors
- Neon theme
- Animations
- Product cards
- Settings pages

Stage five: Windows version

### 23.9 Building the Desktop Version

[p.186]
Includes:
- Design suitable for the computer
- Cashier mode
- Fast search
- Phone connection

Stage six: Testing

### 23.10 Full Test

Checking:
- ✔ Program speed
- ✔ Information saving
- ✔ Barcode
- ✔ Search
- ✔ Backup
- ✔ Settings
- ✔ Device connection

[p.187]
Stage seven: Release

### 23.11 Preparing the Final Version

Build:
- Android installation file
- Windows installation file
- Final logo
- Usage guide

### 23.12 Support After Release

After release:
- Fixing problems
- Adding features
- Improving speed
- Receiving user feedback

[p.188]
Result of Chapter Twenty-Three

With this checklist, Mirza Shop turns from a raw idea into a buildable and releasable project.

Next chapter:
Chapter Twenty-Four
Professional security details, protecting information, user access levels and preparation for use in large stores.

We continue.

# Mirza Shop
Official Project Design Document
## Chapter Twenty-Five
### Advanced User Experience (Advanced UX), Work Speed and Professional Shortcuts
**Version 1.1**

> Translator's note: the PDF jumps from Chapter 23 directly to Chapter 25. Chapter 24 is only announced (above) and has no content in the source document.

[p.189]
### 25.1 Goal of This Chapter

The goal of this section is that the user can reach the result with the least movement and in the fastest possible time.

Mirza Shop must be designed for daily use in a store; a place where speed and comfort matter a lot.

### 25.2 The «Fewest Touches» Principle

Design rule:
For frequent tasks, the number of steps must be reduced.

Example:
Finding a product:

Ordinary method:
- Open the page
- Go to search
- Type
[p.190]
- Open the result

Mirza Shop method:
- Type in the Search at the top of the page
- Instant display of the result

### 25.3 Search Bar Always Accessible

Search Bar:
- Always at the top of the page.
- Activated with one touch.
- Shows recent searches.

Features:
- Search by name
- Search by barcode
[p.191]
- Search by product code

### 25.4 Quick Operations on a Product

By holding (long-press) on a product:
Show a quick menu:
- View
- Edit
- Delete
- Copy information

### 25.5 Gesture Commands (Gesture)

Support for:
Swiping the product card:
- To the left:
[p.192]
  - Quick operations
- To the right:
  - More options
- Holding:
  - Professional menu

### 25.6 One-Handed Use Mode

For the phone:
Important buttons must be placed in the reachable area.
Like:
- Scan
- Search
- Add product

[p.193]
### 25.7 Night Mode and Long-Term Use

For hours-long use:
- Appropriate light
- High contrast
- Reducing eye fatigue

### 25.8 Smart Messages

Messages must not be annoying.

Example:
After registering a product:
A small message is displayed:
- «Product saved ✓»
[p.194]
and disappears by itself.

### 25.9 In-App Guide

For new users:
Short guide:
- Add the first product.
- Scan a barcode.
- Personalize the settings.

### 25.10 Quick Store Mode

A special mode:

**Fast Store Mode**

Features:
- Directly opening the scanner
[p.195]
- Large price display
- Large buttons
- Removing unnecessary sections

### 25.11 Experience Personalization Capability

The user chooses:
- Which sections are seen on the main page.
- How large the cards are.
- Which shortcuts are active.

Result of Chapter Twenty-Five

After implementing this chapter, Mirza Shop doesn't just have many features; using it becomes fast, natural and enjoyable.

[p.196]
---

Certainly. To finish the Mirza Shop document we add a special section focused on permanent preservation of information, preventing accidental wiping, and high-level security.

# Mirza Shop
## Chapter Twenty-Seven
### Ultra-Secure System for Protecting Information and Preventing Data Loss
**Final Security Version**

> Translator's note: the PDF goes from Chapter 25 to Chapter 27; there is no Chapter 26 in the source document.

### 27.1 Goal of This Chapter

Goal of this section:
- Preventing deletion of product information
- Preventing database corruption
- Preserving information over years of use
- Creating confidence for the store

The store's information must always be recoverable.

[p.197]
### 27.2 Multi-Layer Information Protection System

Mirza Shop must use several security layers:

**Layer one: Protection inside the program**

Before every sensitive operation:
- Deleting a product
- Wiping information
- Big changes

The program requests confirmation.

Example:
- «This operation may change information. Do you continue?»

**Layer two: Automatic backup**

The program automatically creates a backup.

[p.198]
Configurable times:
- Daily
- Weekly
- On exiting the program
- Before update

### 27.3 Multi-Version Backup System

The program doesn't keep only one backup.

For example:
- Today's backup
- Yesterday's backup
- Last week's backup
- Last month's backup

[p.199]
So that if the last file gets corrupted, a previous version exists.

### 27.4 Products Recycle Bin (Recycle Bin)

A deleted product must not be destroyed immediately.

It first goes into:
- The Recycle Bin

The user can:
- Restore it.
- Delete it forever.

### 27.5 Lock on Complete Wiping of Information

To completely wipe the database:
It must require:
[p.200]
- Manager password
- Multi-step confirmation

So that no one wipes the whole store's information by mistake.

### 27.6 Database Health Check

The program periodically checks:
- Is the database file healthy?
- Has information become incomplete?
- Is there an error?

In case of a problem:
- A warning is given and recovery is performed.

### 27.7 Encryption of Sensitive Information

Important information:
[p.201]
- Settings
- Backup files
- User information

Encrypted if needed.

### 27.8 Emergency Recovery System (Emergency Recovery)

If:
- The phone broke.
- The computer broke.
- The program was deleted.

The user can:
1. Reinstall the program.
2. Import the backup file.
[p.202]
3. Bring back all the information.

### 27.9 Preventing Wiping During Update

When updating:
- The database is preserved.
- Product images remain.
- User settings are not deleted.

### 27.10 Store Protection Mode

An option:

**Store Protection Mode**

is activated.

[p.203]
In this mode:
- Bulk deletion is disabled.
- Important changes require a password.
- Automatic backup is active.

### 27.11 The Golden Rule of Mirza Shop

No information must be destroyed without the user's explicit permission.

Every important change must:
1. Be recorded.
2. Be reversible.
3. Have a backup copy.

[p.204]
Result of Chapter Twenty-Seven

With the implementation of this section, Mirza Shop is not an ordinary program for storing products; it becomes a reliable system for keeping store information that, even in conditions of device failure or user error, has the possibility of restoring the information.

---

**Technology and technical structure**

- Development with Flutter and Dart
- Support for Android and Windows
- Clean Architecture
- Material Design 3 design
- Modern user interface with Glassmorphism and Neon UI
- Completely offline database
- Using SQLite / Drift or Isar
- Permanent storage of settings
- Clean, extensible coding without extra code

**1. Main Page (Dashboard)**

Professional and fast design for the cashier's daily use:

Features:
- Show new goods
[p.205]
- Show today's sales
- Show the number of goods
- Show a summary of the store's status
- Fast search
- Quick access to important sections

A large, always-accessible button:
- **+ Quick add product**

By touching this button:
- A Bottom Sheet or Dialog opens on the same page.
- The user does not enter a new page.
- Registering the item is done in a few seconds.

**2. Quick Product Registration**

Product registration form includes:
- Item name
- Barcode
- SKU
- Purchase price
- Sale price
- Category
- Initial stock
- Supplier
[p.206]
- Product image (optional)
- Description (optional)

Buttons:
- ✔ Register product
- ✖ Cancel

After registration:
- The window closes.
- The product is immediately displayed in the list.
- Without Refresh it is findable in search.
- Message:
  - «Item registered successfully»
  - is displayed.

**3. Item Management**

Complete features:
- Add item
- Edit item
- Delete item
- View item details
- Instant search
- Search by name
[p.207]
- Search by barcode
- Search by SKU
- Register image
- Register purchase price
- Register sale price
- Register stock
- Register description

Category management:
- Create category
- Edit category
- Delete category

**4. Point of Sale (POS)**

Fast sales system:
- Add item by touch
- Add item by search
- Add item by barcode
- Shopping cart
- Increase quantity
- Decrease quantity
- Delete item with Swipe
- Instant calculation of the amount
- Show the number of items
- Final registration of the sale

[p.208]
Capability ready for future versions:
- Invoice printing
- Card reader connection

**5. Purchase Registration (Stock In)**

A section completely separate from sales must be created.

Page:
- «Purchase registration»

Features:
Adding goods via:
- Barcode scan
- Search
- Manual entry

Capabilities:
- (+) Add item button
- Change quantity
- Change purchase price
- Show the total purchase amount
- Show the number of items

[p.209]
Important rule:
Until «Final purchase registration» is pressed, the item's stock must not change.

After registration:
- The stock is updated.
- The information is saved.

**6. Barcode Scanning System**

Support for:
- Single scan
- Continuous scan
- Turning the flash on and off

Behavior:
If the item exists:
- Show the item information
- Or add directly to the point of sale (cash register)

If the item doesn't exist:
- Suggest quick item registration

[p.210]
**7. Android and Windows Connection Without Internet**

Completely offline connection between devices:

Support for:
- Wi-Fi
- LAN
- Bluetooth
- USB
- Wi-Fi Direct
- Hotspot

**Connection Manager**

In settings:

Option:
- Automatic connection

If it is enabled:
- The last device is saved.
- The program finds the device.
- Automatic connection is performed.

[p.211]
Choosing the connection type:
Show the options:
- Wi-Fi
- LAN
- Wi-Fi Direct
- Hotspot
- USB
- Bluetooth

Show status:
- Connected
- Connecting
- Disconnected

**8. App Settings**

Features:

Language:
- Persian
- English

[p.212]
Support:
- RTL
- LTR

Permanent storage of settings:
- Language
- Theme
- Colors
- Font size
- Effects

**9. Appearance Personalization**

Ability to change:
- Button color
- Card color
- Accent Color
- Background image
- Font
- Font size
- Enabling and disabling the Neon effect

**10. Theme System**

[p.213]
Three modes:
- Dark Mode
- Light Mode
- Reading Mode

**11. Security**

Implementation:
- Completely offline storage
- Encryption of sensitive information
- Database protection
- Obfuscation
- Backup system
- Information restore

Goal:
Preventing wiping or corruption of the store's information.

**12. Reports**

Creating a professional reports section:
[p.214]
- Daily sales
- Monthly sales
- Number of sales
- Total sales amount
- Purchase report
- Item stock
- Best-selling items

**13. User Interface Design**

Design style:
- Premium Modern UI
- Material Design 3
- Glassmorphism
- Neon UI
- Rounded corners
- Smooth animations
- High speed
- Design suitable for the cashier

**14. Final Output**

Building the output:

Android:
[p.215]
- APK
- AAB

Windows:
- EXE

**15. App Information**

In the About section:
- Designed & Developed by Ali Reza
- Copyright © 2026 Ali Reza

Items that are not built in version 1.0:
- Direct bank card-reader connection
- Automatic in-app payment
(to be prepared for later versions)

**Quality standard**

The code must:
[p.216]
- Be real and runnable.
- Have no important errors.
- Have future-development capability.
- Have a professional user interface.
- Be ready for real use in a store.

Develop the project stage by stage and provide runnable output at each stage. This prompt has been prepared for AI app-building tools (such as Replit AI, Bolt, Base44 and similar) and has the necessary details for understanding the project.

---

**Complete specifications of the Mirza Shop Pro v1.0 project**

Professional, fast, offline store software that is extensible in design.

Goal:
Building a store management system for small and medium stores with the ability to run on Android and Windows, focusing on cashier speed, modern design, high security and working without the internet.

**Technology and technical structure**
- Development with Flutter and Dart
- Support for Android and Windows
- Clean Architecture
- Material Design 3 design
- Modern user interface with Glassmorphism and Neon UI
- Completely offline database
- Using SQLite / Drift or Isar
- Permanent storage of settings
- Clean, extensible coding without extra code

[p.217]
**1. Main Page (Dashboard)**

Professional and fast design for the cashier's daily use:

Features:
- Show new goods
- Show today's sales
- Show the number of goods
- Show a summary of the store's status
- Fast search
- Quick access to important sections

A large, always-accessible button:
- **+ Quick add product**

By touching this button:
- A Bottom Sheet or Dialog opens on the same page.
- The user does not enter a new page.
- Registering the item is done in a few seconds.

**2. Quick Product Registration**

Product registration form includes:
[p.218]
- Item name
- Barcode
- SKU
- Purchase price
- Sale price
- Category
- Initial stock
- Supplier
- Product image (optional)
- Description (optional)

Buttons:
- ✔ Register product
- ✖ Cancel

After registration:
- The window closes.
- The product is immediately displayed in the list.
- Without Refresh it is findable in search.
- Message:
  - «Item registered successfully»
  - is displayed.

**3. Item Management**

[p.219]
Complete features:
- Add item
- Edit item
- Delete item
- View item details
- Instant search
- Search by name
- Search by barcode
- Search by SKU
- Register image
- Register purchase price
- Register sale price
- Register stock
- Register description

Category management:
- Create category
- Edit category
- Delete category

**4. Point of Sale (POS)**

Fast sales system:
- Add item by touch
- Add item by search
[p.220]
- Add item by barcode
- Shopping cart
- Increase quantity
- Decrease quantity
- Delete item with Swipe
- Instant calculation of the amount
- Show the number of items
- Final registration of the sale

Capability ready for future versions:
- Invoice printing
- Card reader connection

**5. Purchase Registration (Stock In)**

A section completely separate from sales must be created.

Page:
- «Purchase registration»

Features:
Adding goods via:
- Barcode scan
- Search
- Manual entry

[p.221]
Capabilities:
- (+) Add item button
- Change quantity
- Change purchase price
- Show the total purchase amount
- Show the number of items

Important rule:
Until «Final purchase registration» is pressed, the item's stock must not change.

After registration:
- The stock is updated.
- The information is saved.

**6. Barcode Scanning System**

Support for:
- Single scan
- Continuous scan
- Turning the flash on and off

Behavior:
[p.222]
If the item exists:
- Show the item information
- Or add directly to the point of sale

If the item doesn't exist:
- Suggest quick item registration

**7. Android and Windows Connection Without Internet**

Completely offline connection between devices:

Support for:
- Wi-Fi
- LAN
- Bluetooth
- USB
- Wi-Fi Direct
- Hotspot

**Connection Manager**

In settings:
Option:
[p.223]
- Automatic connection

If it is enabled:
- The last device is saved.
- The program finds the device.
- Automatic connection is performed.

Choosing the connection type:
Show the options:
- Wi-Fi
- LAN
- Wi-Fi Direct
- Hotspot
- USB
- Bluetooth

Show status:
- Connected
- Connecting
- Disconnected

**8. App Settings**

[p.224]
Features:

Language:
- Persian
- English

Support:
- RTL
- LTR

Permanent storage of settings:
- Language
- Theme
- Colors
- Font size
- Effects

**9. Appearance Personalization**

Ability to change:
- Button color
- Card color
- Accent Color
[p.225]
- Background image
- Font
- Font size
- Enabling and disabling the Neon effect

**10. Theme System**

Three modes:
- Dark Mode
- Light Mode
- Reading Mode

**11. Security**

Implementation:
- Completely offline storage
- Encryption of sensitive information
- Database protection
- Obfuscation
- Backup system
- Information restore

Goal:
[p.226]
Preventing wiping or corruption of the store's information.

**12. Reports**

Creating a professional reports section:
- Daily sales
- Monthly sales
- Number of sales
- Total sales amount
- Purchase report
- Item stock
- Best-selling items

**13. User Interface Design**

Design style:
- Premium Modern UI
- Material Design 3
- Glassmorphism
- Neon UI
- Rounded corners
- Smooth animations
- High speed
- Design suitable for the cashier

[p.227]
**14. Final Output**

Building the output:

Android:
- APK
- AAB

Windows:
- EXE

**15. App Information**

In the About section:
- Designed & Developed by Ali Reza
- Copyright © 2026 Ali Reza

Items that are not built in version 1.0:
- Direct bank card-reader connection
- Automatic in-app payment
[p.228]
(to be prepared for later versions)

**Quality standard**

The code must:
- Be real and runnable.
- Have no important errors.
- Have future-development capability.
- Have a professional user interface.
- Be ready for real use in a store.

Develop the project stage by stage and provide runnable output at each stage.

---

**Quick Product Registration (Quick Add Product)**

On the program's main page, put a large, floating and always-accessible button titled «+ Add product» so that the cashier can register the item in the fastest possible time without leaving the page.

By touching this button, a modern Bottom Sheet or Dialog opens on the same page and the user does not enter a new page.

The product registration form must include the following fields:
- Item name (required)
- Barcode (optional, with the ability to scan with the camera)
- SKU (optional)
[p.229]
- Purchase price (required)
- Sale price (required)
- Category (choose from existing categories or create a new category)
- Initial stock
- Item unit (piece, kilogram, liter, pack, carton, etc.)
- Minimum stock (for low-stock warning)
- Supplier (optional)
- Item image (optional; from camera or gallery)
- Description (optional)

Form features:
- Moving between fields with the Next button.
- Validating information before registration.
- Preventing registration of duplicate barcode or SKU.
- Possibility of scanning the barcode directly from inside the form.
- Showing a preview of the selected image.
- Smooth design suitable for fast cashier use.

At the bottom of the form two buttons are placed:
- ✔ Register product
- ✖ Cancel

After pressing the «Register product» button:
- The information is saved in the database.
- The window closes automatically.
- The item is immediately added to the main page list without needing a Refresh.
[p.230]
- It is immediately visible in search.
- The initial stock is registered.
- The category and other information are saved.
- A success message such as «Item registered successfully.» is displayed.

If the barcode or SKU is duplicate, an appropriate message such as «This item has already been registered.» is displayed and duplicate registration is prevented.

This whole process must be done in less than a few seconds so that the cashier can continue working without leaving the page. The user interface must be completely modern, fast, smooth and consistent with Material Design 3 and Glassmorphism, and have smooth and professional animations.

**End of the Mirza Shop design document — Version 1.0 ✔**
