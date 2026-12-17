# Object IDs

New app ID `96f4c43f-99dc-4728-9595-b316806bd05d` (12 Dec 2026; replaces 1847f862-8f8f-41bf-9bc1-e3093dc9c5b5,
never released), version 2.0.0.0. Declared range `73569801-73569825`.

Inventory Health Check 2.0.0.0 (42779fdc-...) declares the same range. IDs were picked per object type so that no
ID is used by both apps: it uses tables 801-803, pages 801-803, enums 801-804, codeunits 801-808, permission sets
801-802, queries 801-809 and report 801, and has no table or page extensions. The parked EU Digital Product
Passport starts at 73569825. Check both before adding an object here.

`GSO Upgrade` still moves Job Queue Entries from 73030593 (the GSO Job Queue ID up to 1.29.1.0); that number is
historical, not an object of this app.

| Type | Object | Old ID | New ID |
|---|---|---|---|
| Table | GSO Setup | 73030575 | 73569804 |
| Table | GSO Calculation Log | 73030576 | 73569805 |
| Table | GSO Planning Proposal | 73030577 | 73569806 |
| Table extension | GSO Item Ext (Item) | 73030575 | 73569801 |
| Field (Item) | GSO IP Exclude From Planning | 73030575 | 73569801 |
| Field (Item) | GSO Service Level % | 73030576 | 73569802 |
| Page | GSO Setup | 73030575 | 73569804 |
| Page | GSO Calculation Log | 73030576 | 73569805 |
| Page | GSO Planning Worksheet | 73030577 | 73569806 |
| Page extension | GSO Item Card Ext | 73030575 | 73569801 |
| Page extension | GSO Item List Ext | 73030576 | 73569802 |
| Enum | GSO Calculation Type | 73030575 | 73569805 |
| Enum | GSO Result Code | 73030576 | 73569806 |
| Enum | GSO Policy Recommendation | 73030577 | 73569807 |
| Enum | GSO EOQ Write Target | 73030578 | 73569808 |
| Enum | GSO Cost Source | 73030579 | 73569809 |
| Codeunit | GSO Demand Statistics | 73030585 | 73569809 |
| Codeunit | GSO Math | 73030586 | 73569810 |
| Codeunit | GSO Safety Stock | 73030587 | 73569811 |
| Codeunit | GSO Reorder Point | 73030588 | 73569812 |
| Codeunit | GSO EOQ | 73030589 | 73569813 |
| Codeunit | GSO Policy Advisor | 73030590 | 73569814 |
| Codeunit | GSO Run All | 73030591 | 73569815 |
| Codeunit | GSO Planning Provider | 73030592 | 73569816 |
| Codeunit | GSO Job Queue | 73030593 | 73569817 |
| Codeunit | GSO Install | 73030594 | 73569818 |
| Codeunit | GSO Upgrade | 73030595 | 73569819 |
| Codeunit | GSO Telemetry | 73030596 | 73569820 |
| Permission set | GSO | 73030575 | 73569803 |
| Permission set | GSO - User | 73030576 | 73569804 |
