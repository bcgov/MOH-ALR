// EHIS-6275 AC2 - Load MHO Name / MHO Email / MHO Afterhours Phone on LHA records
// Scope : Account, Record Type = PHOCS HA Hierarchy (HA_Hierarchy), Type = 3-LHA
//         HA is resolved via Parent.Parent (HA -> HSDA -> LHA)
// Matching: HA and LHA names are case-insensitive (leading/trailing spaces ignored).
// Interior LHAs are NOT updated. "Leave blank" in the AC = field is not touched.
// Run   : Developer Console -> Debug -> Open Execute Anonymous Window -> paste -> Execute
//         Re-runnable: records that already hold the right values are skipped (not saved again). All-or-nothing: any DML error rolls back everything.

// ---- HA-wide values (applied to ALL LHAs under the HA; MHO Email not touched) ----
Map<String, Map<String, String>> haWide = new Map<String, Map<String, String>>{
    'Northern'         => new Map<String, String>{ 'name' => 'After Hours On-Call MHO', 'phone' => '1-833-214-3274' },
    'Vancouver Island' => new Map<String, String>{ 'name' => 'After Hours On-Call MHO', 'phone' => '1-800-204-6166' },
    'Fraser'           => new Map<String, String>{ 'name' => 'After Hours On-Call MHO', 'phone' => '604-527-4806' }
};

// ---- Vancouver Coastal: per-LHA values ----
String vchHa = 'Vancouver Coastal';
String vchPhone = '604-527-4893';
Map<String, List<String>> vchByLha = new Map<String, List<String>>{
    'Central Coast'               => new List<String>{ 'Alex Choi', 'alexandra.choi1@vch.ca' },
    'North Vancouver'             => new List<String>{ 'Alex Choi', 'alexandra.choi1@vch.ca' },
    'Powell River'                => new List<String>{ 'Alex Choi', 'alexandra.choi1@vch.ca' },
    'West Vancouver/Bowen Island' => new List<String>{ 'Alex Choi', 'alexandra.choi1@vch.ca' },
    'Richmond'                    => new List<String>{ 'Meena Dawar', 'meena.dawar@vch.ca' },
    'Howe Sound'                  => new List<String>{ 'Ceinwen Pope', 'ceinwen.pope1@vch.ca' },
    'Bella Coola Valley'          => new List<String>{ 'Moliehi Khaketla', 'Moliehi.khaketla@vch.ca' },
    'Sunshine Coast'              => new List<String>{ 'Moliehi Khaketla', 'Moliehi.khaketla@vch.ca' },
    'Vancouver - Centre North'    => new List<String>{ 'Michael Schwandt', 'michael.schwandt@vch.ca' },
    'Vancouver - City Centre'     => new List<String>{ 'Michael Schwandt', 'michael.schwandt@vch.ca' },
    'Vancouver - Midtown'         => new List<String>{ 'Michael Schwandt', 'michael.schwandt@vch.ca' },
    'Vancouver - Northeast'       => new List<String>{ 'Michael Schwandt', 'michael.schwandt@vch.ca' },
    'Vancouver - South'           => new List<String>{ 'Michael Schwandt', 'michael.schwandt@vch.ca' },
    'Vancouver - Westside'        => new List<String>{ 'Michael Schwandt', 'michael.schwandt@vch.ca' }
};

// ---- Case-insensitive lookup keys (lower-cased) -> original mapping names ----
Map<String, String> haKeyToName = new Map<String, String>();
for (String h : haWide.keySet()) { haKeyToName.put(h.toLowerCase(), h); }
String vchKey = vchHa.toLowerCase();
Map<String, String> lhaKeyToName = new Map<String, String>();
for (String l : vchByLha.keySet()) { lhaKeyToName.put(l.toLowerCase(), l); }

List<Account> toUpdate = new List<Account>();
Integer skipped = 0; // matched, but already holding the right values
Map<String, Integer> countByHa = new Map<String, Integer>(); // matched LHAs per HA (updated + skipped)
Set<String> vchMatched = new Set<String>();
List<String> vchUnmatched = new List<String>();

for (Account lha : [
    SELECT Id, Name, Parent.Parent.Name, MHOName__c, MHOEmail__c, MHOAfterhoursPhone__c
    FROM Account
    WHERE RecordType.DeveloperName = 'HA_Hierarchy'
    AND Type = '3-LHA'
]) {
    String haOrg = lha.Parent?.Parent?.Name;
    if (haOrg == null) { continue; }
    String haKey = haOrg.trim().toLowerCase();
    String ha;          // mapping name (as written in this script) the org HA matched
    String newName;
    String newEmail;    // null = MHO Email not touched
    String newPhone;

    if (haKeyToName.containsKey(haKey)) {
        ha = haKeyToName.get(haKey);
        newName  = haWide.get(ha).get('name');
        newPhone = haWide.get(ha).get('phone');
    } else if (haKey == vchKey) {
        ha = vchHa;
        String lhaName = lhaKeyToName.get(lha.Name == null ? '' : lha.Name.trim().toLowerCase());
        if (lhaName == null) { vchUnmatched.add(lha.Name); continue; }
        vchMatched.add(lhaName);
        List<String> mho = vchByLha.get(lhaName);
        newName  = mho[0];
        newEmail = mho[1];
        newPhone = vchPhone;
    } else {
        continue; // Interior / any other HA - not in scope
    }
    countByHa.put(ha, (countByHa.containsKey(ha) ? countByHa.get(ha) : 0) + 1);

    // Skip if the record already holds these values. Name/Phone: exact compare.
    // Email: case-insensitive - Salesforce stores Email fields in lower case.
    Boolean same = newName.equals(lha.MHOName__c)
        && newPhone.equals(lha.MHOAfterhoursPhone__c)
        && (newEmail == null || newEmail.equalsIgnoreCase(lha.MHOEmail__c));
    if (same) { skipped++; continue; }

    Account upd = new Account(Id = lha.Id, MHOName__c = newName, MHOAfterhoursPhone__c = newPhone);
    if (newEmail != null) { upd.MHOEmail__c = newEmail; }
    toUpdate.add(upd);
}

if (!toUpdate.isEmpty()) { update toUpdate; }

// ---- Summary (filter debug log by USER_DEBUG) ----
System.debug('EHIS-6275 | Total LHA records updated: ' + toUpdate.size());
System.debug('EHIS-6275 | Skipped (already had the right values): ' + skipped);
for (String ha : countByHa.keySet()) {
    System.debug('EHIS-6275 | ' + ha + ' matched : ' + countByHa.get(ha));
}
for (String ha : haWide.keySet()) {
    if (!countByHa.containsKey(ha)) { System.debug('EHIS-6275 | WARNING - no LHAs found for HA: ' + ha); }
}
if (!countByHa.containsKey(vchHa)) { System.debug('EHIS-6275 | WARNING - no LHAs found for HA: ' + vchHa); }
for (String lhaName : vchByLha.keySet()) {
    if (!vchMatched.contains(lhaName)) { System.debug('EHIS-6275 | WARNING - VCH LHA in mapping not found in org: ' + lhaName); }
}
for (String lhaName : vchUnmatched) {
    System.debug('EHIS-6275 | WARNING - VCH LHA in org with no mapping (not updated): ' + lhaName);
}
