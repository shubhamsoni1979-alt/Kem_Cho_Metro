# Play Console answers

These match version 1.0.0. Update them whenever the app starts collecting something new.

## App access

Some features need a login and a location at a station. Give reviewers:

- the email and password of a test account
- this note: "Tapping 'I'm on the metro' needs the phone to be within 100 metres of an Ahmedabad Metro station. Everything on Home, Friends, Passport, Profile and Settings works anywhere. A video of the ride room is linked here: [LINK]."

Record that video at a station. Without it a reviewer cannot see the chat or random games.

## Data safety

**Overview**

| Question | Answer |
| --- | --- |
| Does the app collect or share required user data types? | Yes |
| Is all data encrypted in transit? | Yes |
| How do users create an account? | Username and password (email) |
| Can users request deletion? | Yes, in the app and at `https://YOUR-SITE/privacy/#delete-your-account` |
| Is any data shared with third parties? | No. Supabase stores it for you as a service provider |

**Data types.** Every item is collected, not shared.

| Data type | What it is | Required? | Purpose |
| --- | --- | --- | --- |
| Email address | Login | Required | Account management |
| User IDs | Account ID and nickname | Required | App functionality, account management |
| Precise location | Phone location when the rider taps "I'm on the metro", and the station that results | Optional | App functionality, fraud prevention and security |
| Other in-app messages | Ride room and private messages | Optional | App functionality |
| App interactions | Check-ins, ride streak, stamps, friends, games | Optional | App functionality |
| Other user-generated content | Reports about riders and messages | Optional | Fraud prevention, security and compliance |

Answer **No** to "processed ephemerally" for location. The coordinates are discarded, but the station they matched is saved with the account.

Do not tick crash logs, device IDs, contacts, photos, audio, payments or advertising: the app collects none of these.

## Target audience

- Age group: **18 and over** only
- Appeals to children: **No**
- Turn on the option to restrict minors, if the Console shows it

## Content rating questionnaire

| Question | Answer |
| --- | --- |
| Category | Social or communication |
| Violence, sexual content, drugs, gambling, strong language made by the app | No |
| Can users interact or exchange content? | Yes |
| Can users share their location with other users? | Yes, the station they checked in to |
| Is user content moderated? | Yes: word filter, reports, blocks and bans |
| Digital purchases | No |

The rating is calculated from these answers and may come out below 18. The 18+ limit comes from Target audience and the sign-up checkbox.

## Child safety standards

Google requires this for Social apps and random chat apps, even for adults.

- Published standards: your public Community rules page
- In-app reporting: Yes, on every rider and message
- Contact: a named person whose mailbox is read daily
- Before you tick the legal compliance boxes, decide who checks reports, and how they will report abuse material to the authorities

## Other declarations

| Declaration | Answer |
| --- | --- |
| Government app | No |
| Ads | No |
| Advertising ID | No |
| Financial features | None |
| Health features | None |
| News app | No |
| Background location | Not used |
