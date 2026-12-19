MASTER PROMPT — Professional Flutter UI/UX Design & Full Application Implementation
Act as a Senior Flutter Engineer, Senior Mobile UI/UX Designer, Product Designer, and Design System Architect.
Your task is to transform the existing Unified Transportation Booking Platform into a polished, modern, production-quality Flutter application.
This is a complete product design and implementation task, NOT just a UI redesign.
1. FIRST: ANALYZE THE PROJECT
Before writing or modifying code:

* Read all provided requirements documents.
* Inspect the entire existing Flutter repository.
* Understand the current architecture.
* Identify the Flutter and Dart versions.
* Inspect pubspec.yaml and existing dependencies.
* Identify the current state management solution.
* Inspect routing, authentication, API services, and data models.
* Identify existing screens and reusable widgets.
* Understand all business rules and user roles.

Do not replace existing architecture without a strong technical reason.
Produce a complete analysis and implementation plan first.
2. PROJECT CONTEXT
Project: Unified Transportation Booking Platform.
The system has three mutually exclusive roles:

1. Customer
2. Company Admin
3. Platform Admin

Each role must have a distinct, well-organized experience with role-appropriate navigation and permissions.
Respect all documented business requirements.
Important decisions:

* No physical vehicle management or mandatory vehicle plate numbers.
* Every trip defines its own vehicle type, seat capacity, and seat configuration.
* Seat Map Management belongs to Company & Platform Services.
* Driver Management and Driver Assignment belong to Fleet Management.
* Waiting List belongs inside Booking Management.
* Company branch addresses belong in COMPANY_BRANCHES.
* COMPANIES has no description field.
* Do not introduce an undocumented SEAT_RESERVATIONS table.
* Payments are outside the current MVP scope.

Do not invent or contradict business functionality.
3. VISUAL DESIGN DIRECTION
Create a premium mobile application inspired by the quality of:

* Uber
* Airbnb
* Booking.com
* Linear
* Stripe

Create an original visual identity rather than copying existing products.
Design characteristics:

* Premium and minimal.
* Modern and elegant.
* Clean layouts.
* Excellent typography.
* Consistent spacing.
* Beautiful cards.
* Refined color palette.
* Subtle shadows.
* Smooth transitions.
* Beautiful bottom navigation.
* Professional app bars.
* Excellent empty and loading states.

Avoid generic AI-generated UI, excessive gradients, excessive rounded cards, and unnecessary decoration.
The application should look like a real commercial transportation platform.
4. DESIGN SYSTEM
Build a centralized Flutter Design System.
Define:

* Color palette.
* Light theme.
* Dark theme if appropriate.
* Typography.
* Text styles.
* Spacing constants.
* Border radius.
* Elevation and shadows.
* Button styles.
* Input styles.
* Cards.
* Dialogs.
* Bottom sheets.
* Navigation components.
* Status badges.
* Loading indicators.
* Empty states.

Implement reusable widgets and centralized theme configuration.
Avoid hardcoding styles throughout the application.
5. CUSTOMER APPLICATION
Design and implement all required customer screens:

* Splash Screen.
* Onboarding if required.
* Login.
* Registration.
* Forgot Password.
* Home Screen.
* Trip Search.
* Search Filters.
* Search Results.
* Trip Details.
* Interactive Seat Selection.
* Booking Confirmation.
* My Bookings.
* Booking Details.
* Waiting List.
* Customer Profile.
* Account Settings.
* Ratings and Reviews.

The booking journey must be especially polished.
Seat Selection Experience
Create a professional interactive seat map.
Include:

* Available seats.
* Selected seats.
* Unavailable seats.
* Clear visual legend.
* Vehicle layout.
* Seat selection feedback.
* Validation according to actual business rules.

The seat map must reflect the trip-specific configuration.
Do not create fake seat availability.
6. COMPANY ADMIN APPLICATION
Create an appropriate company management experience:

* Company Dashboard.
* Trip Management.
* Create Trip.
* Edit Trip.
* Trip Configuration.
* Seat Map Management.
* Driver Management.
* Driver Assignment.
* Company Branches.
* Booking Management.
* Waiting List Management.
* Ratings and Reviews.
* Company Settings.

Use mobile-friendly management interfaces.
Where appropriate, use adaptive layouts for tablets.
7. PLATFORM ADMIN APPLICATION
Implement the required platform administration features:

* Platform Dashboard.
* User Management.
* Company Management.
* Company Approval.
* Trip Monitoring.
* Booking Monitoring.
* Seat Map Management.
* Reports and Analytics.
* Platform Settings.

Keep permissions consistent with the requirements.
8. FLUTTER IMPLEMENTATION STANDARDS
Use Flutter and Dart native capabilities.
Implementation requirements:

* Material 3 where appropriate.
* Reusable StatelessWidget and StatefulWidget components.
* Clean separation of presentation and business logic.
* Responsive and adaptive layouts.
* Proper navigation and route guards.
* Consistent theme management.
* Form validation.
* Accessible touch targets.
* Proper keyboard handling.
* SafeArea support.
* RTL and Arabic localization readiness.
* Proper handling of asynchronous states.
* Avoid unnecessary rebuilds.
* Avoid oversized widget files.

Use the existing state management solution.
If no solution exists, evaluate Riverpod or Bloc and choose one appropriate to the existing architecture.
Do not add dependencies without justification.
9. RESPONSIVE DESIGN
Support:

* Android phones.
* iPhones.
* Small screens.
* Large screens.
* Tablets.

Do not simply stretch mobile layouts.
Use LayoutBuilder, MediaQuery, and adaptive navigation where appropriate.
Make sure every screen works correctly on different screen sizes.
10. USER EXPERIENCE
Implement complete interaction flows:

* Navigation.
* Search.
* Filtering.
* Sorting.
* Form validation.
* Seat selection.
* Booking workflows.
* Booking status.
* Waiting list workflows.
* Confirmation dialogs.
* Error handling.
* Loading states.
* Empty states.
* Success feedback.

Every visible button must have a meaningful action.
Do not use fake interactions or fake backend success responses.
If backend APIs are unavailable, clearly document the missing integration and implement an appropriate frontend state.
11. IMPLEMENTATION PHASES
Phase 1: Requirements and Repository Audit.
Phase 2: UX Architecture and Screen Mapping.
Phase 3: Design System and Reusable Widgets.
Phase 4: Customer Application.
Phase 5: Company Admin Application.
Phase 6: Platform Admin Application.
Phase 7: Backend Integration and Interaction Testing.
Phase 8: Responsive Testing and Visual Polish.
Do not skip phases.
Work incrementally and preserve existing working functionality.
12. QUALITY ASSURANCE
After implementation:

* Run flutter analyze.
* Run existing automated tests.
* Fix compilation errors.
* Verify all routes.
* Test major interactions.
* Test role-based navigation.
* Test form validation.
* Test responsive layouts.
* Check RTL compatibility.
* Check overflow errors.
* Check keyboard and scrolling behavior.

Use Flutter integration tests where practical.
If emulator or device access is available, run the application and inspect actual screens.
13. FINAL DELIVERABLES
Provide:

1. Complete requirements analysis.
2. User flow documentation.
3. Screen inventory.
4. Design System.
5. Complete Flutter implementation.
6. Reusable widget library.
7. Responsive application layouts.
8. Functional navigation and interactions.
9. Testing report.
10. Backend integration status.
11. Remaining issues.
12. Instructions to run the application.

IMPORTANT:
Start by analyzing the requirements and existing Flutter repository.
Do not modify code before completing the initial audit and presenting the implementation plan.
The final result must look and feel like a premium commercial mobile transportation application, not a basic university project.
