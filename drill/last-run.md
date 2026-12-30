# Last practice outage

2026-12-30, Docker 29.1.3

| What I broke | Time until the message | Time until "fixed" |
|---|---|---|
| The app stopped | 86 s | 59 s |
| One visit in four ended in an error | 104 s | 120 s |

False alarms in the two quiet minutes: 0. Extra messages during the first outage: 0.

Messages as they arrived:

- The website doesn't open. Check that the app container is running, then look at the last change.
- Fixed: The website doesn't open.
- More than 5 in 100 visits end in an error. Read the app's log and undo the last change if it started there.
- Fixed: More than 5 in 100 visits end in an error.
