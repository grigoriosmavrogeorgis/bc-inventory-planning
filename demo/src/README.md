# Inventory Planning Demo Data

Object IDs 60200-60299 (test/demo range 50000-99999).

- `GSO Demo Data` (codeunit 60200) creates seven items, `GSODEMO-SMOOTH`, `-ERRATIC`, `-INTERMIT`,
  `-LUMPY`, `-PERISH`, `-RAMP` and `-NEW`, and posts a year of history for each with the item
  journal: one purchase for opening stock, then one sale per demand day. The numbers are the same on
  every run. Posting groups come from the first inventory item in the company, so use CRONUS or another
  demo company.
- `GSO Test Data` (codeunit 60201) creates the 26 `T-*` items of the test manual's Track B (section
  4.2), with exact history for the 90 days up to the work date, three received purchase orders for
  `T-RCPT` and a stockkeeping unit for `T-SKU` at location `GSOTEST`. It doesn't change the setup: set
  the manual's baseline (section 3) before running the Calculation cases.
- `GSO Demo Setup Ext` adds **Create Demo Data** and **Create Test Data** to the Inventory Planning
  Setup page.
- `GSO Demo` permission set runs the action.
