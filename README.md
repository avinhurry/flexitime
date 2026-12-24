<p align="center">
  <img src="app/assets/images/FLEXITIME_LOGO_COMBINATION.png" alt="Flexitime" width="420">
</p>

# Flexitime

![License](https://img.shields.io/badge/license-MIT-green.svg)

Flexitime is a small Rails app for tracking clock-in/clock-out time, lunch
breaks, weekly hour balances and annual leave.

It's designed around compressed working weeks (37 hours by default), with
carry-over between weeks so overtime or shortfalls roll forward automatically.

I built Flexitime to track my own compressed working week, without the
complexity of a full HR system.

## Features
- Clock in / clock out with optional lunch breaks
- Weekly totals showing required hours and running balance
- Automatic carry over of credit/debt between weeks
- Configurable contracted hours and working days per user
- Annual leave calendar with bank holidays in England and Wales
- Simple personal time tracking workflow (not a full HR system)

## Screenshots

Here's a quick look at the core screens.

### Time entries
Shows worked hours, target, and remaining balance, alongside the weekly entries list.
<p align="center">
  <img src="app/assets/images/screenshots/weekly_summary_screenshot.png" alt="Weekly summary" width="900">
</p>

### New entry screen
Log your start/finish times and optional lunch breaks.
<p align="center">
  <img src="app/assets/images/screenshots/new_time_entry_screenshot.png" alt="New time entry" width="900">
</p>

### Account settings

Manage your email, password and work schedule.
<p align="center">
  <img src="app/assets/images/screenshots/account_screenshot.png" alt="Account settings" width="900">
</p>

## Requirements
- Ruby (see `.tool-versions`)
- PostgreSQL

## Setup

```sh
bundle install
bin/rails db:prepare
```

## Run locally

```sh
bin/dev
```

Then visit: http://localhost:3000

## Tests

```sh
bundle exec rspec
```

JavaScript system specs are skipped by default, including in CI. To include them locally with headless Chrome, run

```sh
SYSTEM_TEST_DRIVER=selenium bundle exec rspec
```

## Documentation
- [Domain model](documentation/domain-model.md)
- [Roadmap](documentation/ROADMAP.md)

## Notes
- Weeks start on Monday (Mon-Sun).
- Required hours for the week are adjusted using the previous week's balance.
- Originally built for personal use, and focused on being simple and reliable.
