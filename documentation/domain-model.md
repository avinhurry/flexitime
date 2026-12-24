```mermaid
erDiagram
  WeekEntry {
    integer id
    datetime beginning_of_week
    integer offset_in_minutes
    integer user_id
    integer required_minutes
  }
  WeekEntry }o--|| User : belongs_to
  User {
    integer id
    string email
    string password_digest
    boolean verified
    datetime created_at
    datetime updated_at
    integer contracted_hours
    integer working_days_per_week
    boolean admin
  }
  TimeEntryBreak {
    integer id
    integer time_entry_id
    datetime break_in
    datetime break_out
    string reason
    datetime created_at
    datetime updated_at
  }
  TimeEntryBreak }o--|| TimeEntry : belongs_to
  TimeEntry {
    integer id
    datetime clock_in
    datetime clock_out
    datetime created_at
    datetime updated_at
    integer user_id
  }
  TimeEntry }o--|| User : belongs_to
  Session {
    integer id
    integer user_id
    string user_agent
    string ip_address
    datetime created_at
    datetime updated_at
  }
  Session }o--|| User : belongs_to
  LeaveSetting {
    integer id
    integer user_id
    decimal entitlement
    integer start_day
    integer start_month
    datetime created_at
    datetime updated_at
  }
  LeaveSetting |o--|| User : belongs_to
  LeaveBooking {
    integer id
    integer user_id
    date starts_on
    date ends_on
    datetime created_at
    datetime updated_at
  }
  LeaveBooking }o--|| User : belongs_to
  DayCredit {
    integer id
    integer user_id
    date credit_date
    string credit_type
    integer credited_minutes
    text note
    datetime created_at
    datetime updated_at
  }
  DayCredit }o--|| User : belongs_to
  BankHoliday {
    integer id
    date date
    string title
    datetime created_at
    datetime updated_at
  }
```
