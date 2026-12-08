
## What is Fixora?

Fixora is a digital construction marketplace that brings together **people who need construction work done**, **skilled construction professionals** and **hardware stores** on one platform.

Today, finding a builder, plumber or electrician usually means relying on referrals, social-media posts and word of mouth. It's hard to check someone's experience or compare prices, and hard to keep a clear record of what was agreed. Many skilled workers struggle to find steady work or market themselves. Hardware stores have products and deals but often can't reach the people planning projects.

Fixora brings services, jobs, materials, messaging, agreements, payments and reviews together in one place. Professionals can build a reputation from real work, portfolios and customer feedback, not only formal qualifications.

## Live prototype

 **[tmosetlha.github.io/FIXORA_PROTOTYPE_MOCKBOARDS](https://tmosetlha.github.io/FIXORA_PROTOTYPE_MOCKBOARDS/)**

The prototype shows the public home page (search, featured categories, sample jobs, top-rated professionals and hardware deals), the login and registration screens with a role chooser, and mock dashboards for each user type.

## Who it's for

| User | What they can do |
|---|---|
| **Clients**: homeowners, tenants, landlords, property managers, businesses | Search and filter professionals, view profiles and portfolios, compare ratings, post jobs with a budget and deadline, receive quotes and hire |
| **Professionals**: builders, electricians, plumbers, painters, architects, carpenters, roofers and more | Create a business profile and portfolio, browse and apply for jobs, send quotations, respond to enquiries and build a verified reputation |
| **Hardware stores and suppliers** | Create a storefront, list materials and tools with prices and stock, promote deals and offer delivery or collection |
| **Administrators** | Verify accounts, moderate listings and reviews, handle reports and disputes, and monitor platform activity |

## Key features

- **Professional search and discovery**: filter by trade, location, rating, availability and experience
- **Profiles and portfolios**: show completed work, skills, service areas and reviews
- **Job posting and applications**: clients post jobs and professionals apply or quote
- **Hardware marketplace**: browse stores, compare products and find deals
- **In-platform messaging**: discussions and negotiations stay linked to the job, quote or order
- **Digital mini-contracts**: both parties accept the scope, price, milestones and dates before work starts, with versioned records
- **Secure payments**: handled by a third-party payment provider, with milestone payments and clear statuses (Pending, Paid, In Progress, Completed, Refund Requested, Disputed)
- **Reviews, ratings and verification**: trust signals built from real transactions
- **Notifications**: for messages, applications, quotes, payments and verification decisions
- **Disputes and refunds**: reviewed by admins using the agreement, messages and payment records

## How it works

1. **Find or post.** A client searches for a professional or posts a job.
2. **Connect.** Professionals apply or quote, and both sides chat on the platform.
3. **Agree.** Scope, price and milestones are captured in a digital mini-contract.
4. **Pay.** The client pays through a secure payment provider, in full or by milestone.
5. **Build.** Progress and payment status are tracked on the platform.
6. **Review.** The client leaves a rating and review, which builds the professional's reputation.

## Business model

- Premium subscriptions for professionals (more visibility, more applications, analytics)
- A service fee on completed deals (around 5% proposed, still being tested)
- Premium storefronts and promoted listings for hardware stores
- Clearly labelled sponsored listings and advertising
- Future services such as verification packages, business tools, and insurance or financing partnerships

## Roadmap

| Phase | Focus |
|---|---|
| **1. Beta website** | Responsive site, registration and login, role-based dashboards, profiles, job posting, hardware listings, core admin |
| **2. Marketplace operations** | Messaging, quotations, notifications, reviews, verification, mini-contracts, payment integration, disputes |
| **3. Mobile app** | Location services, push notifications, camera uploads, mobile messaging |
| **4. Growth and scale** | New regions, larger hardware partners, analytics, business tools, partnerships |

## Repository contents

```
FIXORA/
├── index.html                    # Public landing page
├── dashboard-client.html         # Client dashboard (mock)
├── dashboard-professional.html   # Professional dashboard (mock)
├── dashboard-hardware.html       # Hardware store dashboard (mock)
├── styles.css / script.js        # Landing page styles and logic
├── dashboard.css / dashboard.js  # Shared dashboard styles and logic
└── images/fixora-logo.jpeg
Fixora_Complete_Platform_Proposal_No_Pictures.pdf   # Full platform proposal and functional spec
Fixora_Investor_Pitch_Deck_Complete.pdf             # Investor pitch deck
```

## Tech stack

- **Prototype in this repo:** HTML, CSS and JavaScript (static front end)
- **Planned back end:** PHP and MySQL with role-based authentication, developed locally with XAMPP and Apache NetBeans
- **Future:** API services, cloud hosting, managed databases, mobile apps, and payment and notification integrations

## Running locally

No build step is needed. Clone the repo and open `FIXORA/index.html` in your browser:

```bash
git clone https://github.com/tmosetlha/FIXORA.git
cd FIXORA/FIXORA
# open index.html in your browser
```

## Mission and vision

**Mission:** To empower the construction community through a trusted, innovative and accessible platform that connects people, creates opportunities and helps local businesses grow.

**Vision:** To become a leading digital construction ecosystem where clients, professionals and suppliers build trusted relationships, complete projects more efficiently and grow together.

## Team

- **Tshiamo Mosetlha** ([@tmosetlha](https://github.com/tmosetlha))
- **Bokgabo Mohlala**
- **Thabiso Dlamini**

## License

This project is licensed under the [Apache License 2.0](LICENSE).
