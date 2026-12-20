// TEMP MOCK: remove during backend integration.
//
// Master data the mock server returns from the proposed lookup endpoints
// (DESIGN.md O2) and uses to fill names in contract responses.

const mockCompanyId = 10;
const mockHeadOfficeBranchId = 2;
const mockNewBranchId = 3;

const mockBranchNames = {
  mockHeadOfficeBranchId: 'Head Office',
  mockNewBranchId: 'Kakkanad Branch',
};

/// Accounts: `type` is `Asset` (advance account) or `Expense`.
const mockAccounts = <Map<String, dynamic>>[
  {'id': 1005, 'code': '1210', 'name': 'Imprest Cash Advance', 'type': 'Asset', 'isActive': true},
  {'id': 1006, 'code': '1211', 'name': 'Branch Petty Cash Advance', 'type': 'Asset', 'isActive': true},
  {'id': 2001, 'code': '5010', 'name': 'Office Stationery', 'type': 'Expense', 'isActive': true},
  {'id': 2002, 'code': '5011', 'name': 'Printing & Consumables', 'type': 'Expense', 'isActive': true},
  {'id': 2003, 'code': '5020', 'name': 'Travel & Conveyance', 'type': 'Expense', 'isActive': true},
  {'id': 2004, 'code': '5030', 'name': 'Staff Welfare', 'type': 'Expense', 'isActive': true},
  {'id': 2005, 'code': '5040', 'name': 'Repairs & Maintenance', 'type': 'Expense', 'isActive': true},
  {'id': 2006, 'code': '5050', 'name': 'Postage & Courier', 'type': 'Expense', 'isActive': false},
];

/// Cash and bank books (`bookType` CASH or BANK).
const mockBooks = <Map<String, dynamic>>[
  {'id': 12, 'name': 'HDFC Main Bank', 'bookType': 'BANK'},
  {'id': 14, 'name': 'Main Cash Book', 'bookType': 'CASH'},
  {'id': 15, 'name': 'SBI Current Account', 'bookType': 'BANK'},
];

const mockInstruments = <Map<String, dynamic>>[
  {'id': 3, 'name': 'Cheque'},
  {'id': 4, 'name': 'NEFT'},
  {'id': 5, 'name': 'RTGS'},
  {'id': 6, 'name': 'UPI'},
];

const mockCostCentres = <Map<String, dynamic>>[
  {'id': 14, 'name': 'Administration'},
  {'id': 15, 'name': 'Sales'},
  {'id': 16, 'name': 'Operations'},
  {'id': 17, 'name': 'Facilities'},
];

const mockUsers = <Map<String, dynamic>>[
  {'id': 7, 'name': 'Finance Manager'},
  {'id': 42, 'name': 'Ramesh Kumar'},
  {'id': 55, 'name': 'Anita Nair'},
  {'id': 60, 'name': 'Sanjay Menon'},
  {'id': 63, 'name': 'Vivek Das'},
  {'id': 71, 'name': 'Deepa Thomas'},
  {'id': 72, 'name': 'Arjun Pillai'},
];

Map<String, dynamic>? mockFind(List<Map<String, dynamic>> items, dynamic id) {
  for (final item in items) {
    if (item['id'] == id) return item;
  }
  return null;
}

String mockUserName(int? id) => (mockFind(mockUsers, id)?['name'] as String?) ?? 'User $id';
