*** Settings ***
Documentation   Network interface IPv6 configuration connected to DHCP server
...             and verification tests.

Resource        ../../lib/bmc_redfish_resource.robot
Resource        ../../lib/openbmc_ffdc.robot
Resource        ../../lib/bmc_ipv6_utils.robot
Resource        ../../lib/bmc_network_utils.robot
Resource        ../../lib/protocol_setting_utils.robot
Resource        ../../lib/snmp/redfish_snmp_utils.robot
Resource        ../../lib/snmp/resource.robot
Resource        ../../lib/external_intf/vmi_utils.robot
Resource        ../../lib/bmc_date_and_time_utils.robot
Resource        ../../lib/bmc_ldap_utils.robot
Resource        ../../lib/certificate_utils.robot
Resource        ../../lib/bmc_redfish_ipv6_resource.robot

Library         Collections
Library         OperatingSystem
Library         Process
Library         Telnet

Test Teardown   Test Teardown Execution
Suite Setup     Suite Setup Execution
Suite Teardown  Suite Teardown Execution

Test Tags       BMC_IPv6_Config

*** Variables ***
# Remote DHCP test bed server. Leave variables EMPTY if server is configured local
# to the test where it is running else if remote pass the server credentials
# -v SERVER_IPv6:xx.xx.xx.xx
# -v SERVER_USERNAME:root
# -v SERVER_PASSWORD:*********

${SERVER_USERNAME}                ${EMPTY}
${SERVER_PASSWORD}                ${EMPTY}
${SERVER_IPv6}                    ${EMPTY}
${test_ipv6_addr}                 2001:db8:1:1:250:56ff:fe8a:668
${test_ipv6_addr1}                2001:db8:1:1:250:56ff:fe8a:669
${CA_CERTIFICATES_COUNT}          3
${LDAP_CLIENT_CERT_FILE}          ${EMPTY}
${LDAP_CLIENT_CERT_FILE_REPLACE}  ${EMPTY}

*** Test Cases ***

Get SLAAC And Static IPv6 Address And Verify Connectivity
    [Documentation]  Fetch the SLAAC and Static IPv6 address
    ...    and verify ping and SSH connection.
    [Tags]  Get_SLAAC_And_Static_IPv6_Address_And_Verify_Connectivity
    [Template]  Get IPv6 Address And Verify Connectivity

    # Address_type  channel_number
    SLAAC           ${1}
    Static          ${1}
    SLAAC           ${2}
    Static          ${2}


Enable SSH Protocol Via IPv6 And Verify
    [Documentation]  Enable SSH protocol via IPv6 and verify.
    [Tags]  Enable_SSH_Protocol_Via_IPv6_And_Verify
    [Template]  Enable SSH Protocol Via IPv6 Address And Verify

    # IPv6_address_type  channel_number

    SLAAC                ${1}
    Static               ${1}
    SLAAC                ${2}
    Static               ${2}


Verify BMC IPv4 And IPv6 Addresses Accessible Via SSH
    [Documentation]  Verify BMC IPv4 and IPv6 addresses accessible via SSH.
    [Tags]  Verify_BMC_IPv4_And_IPv6_Addresses_Accessible_Via_SSH

    Open Connection And Log In  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}  host=${OPENBMC_HOST}
    Verify SSH Connection Via IPv6


Verify IPv4 And IPv6 Access Concurrently Via Redfish
    [Documentation]  Verify both interfaces access conurrently via redfish.
    [Tags]  Verify_IPv4_And_IPv6_Access_Concurrently_Via_Redfish

    ${dict}=  Execute Process Multi Keyword  ${2}
    ...  Redfish.Patch ${REDFISH_NW_ETH_IFACE}eth0 body={'DHCPv4':{'UseDNSServers':${True}}}
    ...  RedfishIPv6.Patch  ${REDFISH_NW_ETH_IFACE}eth0 body={'DHCPv4':{'UseDNSServers':${True}}}
    Dictionary Should Not Contain Value  ${dict}  False
    ...  msg=One or more operations has failed.
    ${resp}=  Redfish.Get  ${REDFISH_NW_ETH_IFACE}eth0
    ${resp1}=  Redfish1.Get  ${REDFISH_NW_ETH_IFACE}eth0
    Should Be Equal  ${resp.dict["DHCPv4"]['UseDNSServers']}  ${True}
    Should Be Equal  ${resp1.dict["DHCPv4"]['UseDNSServers']}  ${True}


Configure Static IPv6 From SLAAC And Static IPv6 Address
    [Documentation]  Configure static IPv6 by logging in from SLAAC and static IPv6 address.
    [Tags]  Configure_Static_IPv6_From_SLAAC_And_Static_IPv6_Address
    [Template]  Configure Static IPv6 Address From Different IPv6 Assigning Methods

    # Address_type  channel_number
    SLAAC           ${1}
    Static          ${1}
    SLAAC           ${2}
    Static          ${2}


Verify DHCP Toggle On Eth1 Using IPv6
    [Documentation]  Disable and Enable DHCP on Eth1 by logging in
    ...    from SLAAC and static IPv6 address from both interfaces and verify.
    [Tags]  Verify_DHCP_Toggle_On_Eth1_Using_IPv6
    [Template]  Disable Or Enable DHCP On Eth1 From IPv6 Address

    # Address_type  channel_number  DHCP_state.
    SLAAC           ${1}            False
    SLAAC           ${2}            False
    Static          ${1}            False
    Static          ${2}            False
    SLAAC           ${1}            True
    SLAAC           ${2}            True
    Static          ${1}            True
    Static          ${2}            True


Configure IPv4 Address From IPv6 Address And Verify
    [Documentation]  Configure IPv4 address from IPv6 address and verify configuration.
    [Tags]  Configure_IPv4_Address_From_IPv6_Address_And_Verify
    [Template]  Configure IPv4 Address From IPv6 And Verify
    [Teardown]  Delete IP Address  ${test_ipv4_addr}  version=IPv6

    # Address_type  channel_number   test_ipv4_addr
    SLAAC           ${1}             ${test_ipv4_addr}
    SLAAC           ${2}             ${test_ipv4_addr}
    Static          ${1}             ${test_ipv4_addr}
    Static          ${2}             ${test_ipv4_addr}


Modify IPv6 Address From IPv6 Address And Verify
    [Documentation]  Modify IPv6 Address From IPv6 Address And Verify.
    [Tags]  Modify_IPv6_Address_From_IPv6_Address_And_Verify
    [Template]  Modify IPv6 Address From IPv6 Address

    # Address_type  channel_number   test_ipv4_addr
    Static          ${1}             ${test_ipv4_addr}
    Static          ${2}             ${test_ipv4_addr}
    SLAAC           ${1}             ${test_ipv6_addr}
    SLAAC           ${2}             ${test_ipv4_addr}


Modify IPv4 Address From IPv6 Address And Verify
    [Documentation]  Modify IPv4 Address From IPv6 Address And Verify.
    [Tags]  Modify_IPv4_Address_From_IPv6_Address_And_Verify
    [Template]  Modify IPv4 Address From IPv6 Address

    # Address_type  channel_number   test_ipv4_addr
    Static          ${1}             ${test_ipv4_addr}
    Static          ${2}             ${test_ipv4_addr}
    SLAAC           ${1}             ${test_ipv4_addr}
    SLAAC           ${2}             ${test_ipv4_addr}


Verify IPv6 Addresses Can Be Configured And IPs Are Reachable
    [Documentation]  Verify IPv6 addresses are configured properly from different
    ...    IPv6 modes and IPs are reachable.
    [Tags]  Verify_IPv6_Addresses_Can_Be_Configured_And_IPs_Are_Reachable
    [Template]  Configure IPv6 Address In Different IPv6 Modes And Verify Ping

    # Address_type  channel_number
    SLAAC           ${1}
    Static          ${1}


Verify Static IPv4 Functionality In Presence Of Static IPv6
    [Documentation]  Verify static IPv4 functions properly in presence of static IPv6
    ...    by logging in from static/slaac IPv6 address.
    [Tags]  Verify_Static_IPv4_Functionality_In_Presence_Of_Static_IPv6
    [Setup]  Run Keywords
    ...  Configure IPv6 Address On BMC  ${test_ipv6_addr}  ${test_prefix_length}
    ...  AND  Configure IPv6 Address On BMC  ${test_ipv6_addr1}  ${test_prefix_length}  ${None}  ${2}
    [Template]  Verify Static IPv4 Functionality In Presence Of IPv6 Address

    # Address_type  channel_number
    Static          ${1}
    Static          ${2}
    SLAAC           ${1}
    SLAAC           ${2}


Delete Static IPv4 On Eth0 Using IPv6 And Verify
    [Documentation]  Delete static IPv4 address by logging in
    ...    from SLAAC and static IPv6 address on eth0 and verify.
    [Tags]  Delete_Static_IPv4_On_Eth0_Using_IPv6_And_Verify
    [Setup]    Run Keywords
    ...  Add IP Address  ${test_ipv4_addr}  ${test_subnet_mask}  ${test_gateway}
    ...  AND  Add IP Address  ${test_ipv4_addr1}  ${test_subnet_mask}  ${test_gateway}
    [Template]  Delete IPv4 Address From IPv6 And Verify

    # Address_type  channel_number   test_ipv4_addr
    Static          ${1}             ${test_ipv4_addr}
    SLAAC           ${1}             ${test_ipv4_addr1}


Verify Redfish Operations Are Working Via IPv6
    [Documentation]  Verify GET/POST/PATCH redfish operations for IPv6.
    [Tags]  Verify_Redfish_Operations_Are_Working_Via_IPv6
    [Template]  Verify Redfish Operations For IPV6 Address

    # Address_type  channel_number
    Static          ${1}
    Static          ${2}
    SLAAC           ${1}
    SLAAC           ${2}


Verify Telnet Access Is Blocked Via IPv6
    [Documentation]  Verify that telnet connection to BMC via IPv6 is blocked and throws an error.
    [Tags]  Verify_Telnet_Access_Is_Blocked_Via_IPv6
    [Template]  Check Telnet Connection Is Blocked


    # Address_type  channel_number
    SLAAC           ${1}
    Static          ${1}
    SLAAC           ${2}
    Static          ${2}


Enable IPMI Via IPv6 Address And Verify IPMI Works For IPv4 And IPv6
    [Documentation]  Enable IPMI via IPv6 and verify IPMI works for IPv4 and IPv6.
    [Tags]  Enable_IPMI_Via_IPv6_Address_And_Verify_IPMI_Works_For_IPv4_And_IPv6
    [Template]  Enable Or Disable IPMI Via IPv6 And Verify It Works For Both IP Versions

    # ipv6_type   channel_number  enable
    Static       ${1}            ${True}
    Static       ${2}            ${True}
    SLAAC        ${1}            ${True}
    SLAAC        ${2}            ${True}


Disable IPMI Via IPv6 Address And Verify IPMI Does Not Work For IPv4 And IPv6
    [Documentation]  Disable IPMI via IPv6 and verify IPMI dont Work for IPv4 and IPv6.
    [Tags]  Disable_IPMI_Via_IPv6_Address_And_Verify_IPMI_Does_Not_Work_For_IPv4_And_IPv6
    [Template]  Enable Or Disable IPMI Via IPv6 And Verify It Works For Both IP Versions
    [Teardown]  Enable IPMI Protocol  ${True}

    # ipv6_type   channel_number  disable
    Static       ${1}            ${False}
    Static       ${2}            ${False}
    SLAAC        ${1}            ${False}
    SLAAC        ${2}            ${False}


Verify Eth1 DHCPv4 Functionality From IPv6 In Presence Of Static IPv6
    [Documentation]  Verify eth1 DHCPv4 functions properly in presence of static IPv6
    ...    by logging in from static/slaac IPv6 address.
    [Tags]  Verify_Eth1_DHCPv4_Functionality_From_IPv6_In_Presence_Of_Static_IPv6
    [Setup]  Configure IPv6 Address On BMC  ${test_ipv6_addr1}  ${test_prefix_length}
    ...    ${None}  ${2}
    [Template]  Verify Eth1 DHCPv4 Functionality In Presence Of IPv6 Address

    # Address_type  channel_number
    Static          ${2}
    SLAAC           ${2}


Configure SNMP IPv4 Manager Via IPv6 And Verify
    [Documentation]  Configure an SNMP manager using an IPv4 address
    ...    while accessing the BMC through static IPv6 or SLAAC, and verify that
    ...    the SNMP trap is sent successfully.
    [Tags]  Configure_SNMP_IPv4_Manager_Via_IPv6_And_Verify
    [Template]  Configure And Verify SNMP Manager Via IPv6

    # snmp_manager        ipv6_address_type  channel_number
    ${SNMP_MGR1_IP}       Static             ${1}
    ${SNMP_MGR1_IP}       Static             ${2}
    ${SNMP_MGR1_IP}       SLAAC              ${1}


Configure SNMP FQDN Manager Via IPv6 And Verify
    [Documentation]  Configure an SNMP manager using FQDN
    ...    while accessing the BMC through static IPv6 or SLAAC, and verify that
    ...    the SNMP trap is sent successfully.
    [Tags]  Configure_SNMP_FQDN_Manager_Via_IPv6_And_Verify
    [Setup]  Valid Value  SNMP_FQDN
    [Template]  Configure And Verify SNMP Manager Via IPv6

    # snmp_manager        ipv6_address_type  channel_number
    ${SNMP_FQDN}          Static             ${1}
    ${SNMP_FQDN}          SLAAC              ${1}


Configure Invalid Static IPv6 From IPv6 And Verify
    [Documentation]  Configure invalid static IPv6 by logging in from static/slaac IPv6
    ...    address on both interfaces.
    [Tags]  Configure_Invalid_Static_IPv6_From_IPv6_And_Verify
    [Template]  Configure Invalid Static IPv6 From IPv6 Address And Verify

    # ipv6_address_type  channel_number  invalid_ipv6               prefix_length
    Static               ${1}            ${ipv4_hexword_addr}       ${test_prefix_length}
    Static               ${1}            ${invalid_hexadec_ipv6}    ${test_prefix_length}
    Static               ${1}            ${ipv6_multi_short}        ${test_prefix_length}
    Static               ${2}            ${ipv4_hexword_addr}       ${test_prefix_length}
    Static               ${2}            ${invalid_hexadec_ipv6}    ${test_prefix_length}
    Static               ${2}            ${ipv6_multi_short}        ${test_prefix_length}
    SLAAC                ${1}            ${ipv4_hexword_addr}       ${test_prefix_length}
    SLAAC                ${1}            ${invalid_hexadec_ipv6}    ${test_prefix_length}
    SLAAC                ${1}            ${ipv6_multi_short}        ${test_prefix_length}
    SLAAC                ${2}            ${ipv4_hexword_addr}       ${test_prefix_length}
    SLAAC                ${2}            ${invalid_hexadec_ipv6}    ${test_prefix_length}
    SLAAC                ${2}            ${ipv6_multi_short}        ${test_prefix_length}


Verify SSH Access Restricted For Admin And ReadOnly Users Via SLAAC IPv6
    [Documentation]  Try to establish SSH connection via IPv6 to port 22 with admin and
    ...  readonly user and verify.
    [Tags]  Verify_SSH_Access_Restricted_For_Admin_And_ReadOnly_Users_Via_SLAAC_IPv6
    [Setup]  Run Keywords  Set SLAAC Configuration State And Verify  ${True}  [${HTTP_OK}]  ${1}
    ...      AND  Set SLAAC Configuration State And Verify  ${True}  [${HTTP_OK}]  ${2}
    [Template]  SSH To Non Service And Admin User Via IPv6

    # ipv6_type   channel_number  username       role              port
    SLAAC        ${1}            admin_user     Administrator     22
    SLAAC        ${2}            admin_user     Administrator     22
    SLAAC        ${1}            readonly_user  ReadOnly          22
    SLAAC        ${2}            readonly_user  ReadOnly          22


Verify SSH Access Restricted For Admin And ReadOnly Users Via Static IPv6
    [Documentation]  Try to establish SSH connection via IPv6 to port 22 with admin and
    ...  readonly user and verify.
    [Tags]  Verify_SSH_Access_Restricted_For_Admin_And_ReadOnly_Users_Via_Static_IPv6
    [Template]  SSH To Non Service And Admin User Via IPv6

    # ipv6_type   channel_number  username       role              port
    Static       ${1}            admin_user     Administrator     22
    Static       ${2}            admin_user     Administrator     22
    Static       ${1}            readonly_user  ReadOnly          22
    Static       ${2}            readonly_user  ReadOnly          22


Configure NTP Server Configuration Via IPv6 Address And Verify
    [Documentation]  Configure NTP server configuration by logging in from static/slaac IPv6
    ...    address on both interfaces and verify. This works on the setup where router
    ...    advertises network prefix.
    [Tags]  Configure_NTP_Server_Configuration_Via_IPv6_Address_And_Verify
    [Template]  Configure And Verify NTP Over IPv6
    [Setup]  Get NTP Initial Status
    [Teardown]  Run Keywords
    ...  Restore NTP Mode  version=IPv6  AND
    ...  RedfishIPv6.Patch  ${REDFISH_NW_PROTOCOL_URI}  body={'NTP':{'NTPServers': ['${EMPTY}']}}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

    # Address_type  channel_number
    SLAAC           ${1}
    Static          ${1}
    SLAAC           ${2}
    Static          ${2}


Configure LDAP Via IPv6 And Verify Login
    [Documentation]  Configure LDAP via IPv6 for static and SLAAC addresses on eth0 and eth1,
    ...  then verify LDAP user login.
    [Tags]  Configure_LDAP_Via_IPv6_And_Verify_Login
    [Template]  Configure LDAP Using IPv6 Address And Verify Login

    # address_type  channel_number
    SLAAC           ${1}
    Static          ${1}
    SLAAC           ${2}
    Static          ${2}


Configure LDAP Server FQDN Via IPv6 And Verify Login
    [Documentation]  Configure LDAP server using an FQDN-based URI (e.g. ldap://ldap.example.com)
    ...  via IPv6 for SLAAC and static addresses on eth0 and eth1, then verify LDAP user login.
    ...  Prerequisite: The BMC must have a valid DNS server configured so the FQDN can be
    ...  resolved. Pass LDAP_SERVER_FQDN_URI as a fully-qualified ldap:// or ldaps:// URI.
    [Tags]  Configure_LDAP_Server_FQDN_Via_IPv6_And_Verify_Login
    [Setup]  Valid Value  LDAP_SERVER_FQDN_URI
    [Template]  Configure LDAP Using IPv6 Address And Verify Login

    # address_type  channel_number  ldap_server_uri
    SLAAC           ${1}            ${LDAP_SERVER_FQDN_URI}
    Static          ${1}            ${LDAP_SERVER_FQDN_URI}
    SLAAC           ${2}            ${LDAP_SERVER_FQDN_URI}
    Static          ${2}            ${LDAP_SERVER_FQDN_URI}


Configure Valid Static IPv6 Address Via IPv6 Address And Verify
    [Documentation]  Configure Static IPv6 address via IPv6 session on both interfaces
    ...  and verify normalization.
    [Tags]  Configure_Valid_Static_IPv6_Address_Via_IPv6_Address_And_Verify
    [Teardown]  Run Keywords
    ...  Delete All IPv6 Addresses From Both Channels  IPv6
    ...  ${ipv6_zero_compressed}  ${ipv6_normalized_no_leading}  ${ipv6_normalized_first_hextet}
    ...  AND  Test Teardown Execution
    [Template]  Configure IPv6 Address From IPv6 Session

    # Address_type  channel    ipv6_address             prefix_length          ipv6_address_verified

    SLAAC        ${1}   ${ipv6_leading_zeros}       ${test_prefix_length}  ${ipv6_normalized_no_leading}
    Static       ${1}   ${ipv6_leading_zeros}       ${test_prefix_length}  ${ipv6_normalized_no_leading}
    SLAAC        ${2}   ${ipv6_leading_zeros}       ${test_prefix_length}  ${ipv6_normalized_no_leading}
    Static       ${2}   ${ipv6_leading_zeros}       ${test_prefix_length}  ${ipv6_normalized_no_leading}
    SLAAC        ${1}   ${ipv6_first_hextet_zeros}  ${test_prefix_length}  ${ipv6_normalized_first_hextet}
    Static       ${1}   ${ipv6_first_hextet_zeros}  ${test_prefix_length}  ${ipv6_normalized_first_hextet}
    SLAAC        ${2}   ${ipv6_first_hextet_zeros}  ${test_prefix_length}  ${ipv6_normalized_first_hextet}
    Static       ${2}   ${ipv6_first_hextet_zeros}  ${test_prefix_length}  ${ipv6_normalized_first_hextet}
    SLAAC        ${1}   ${ipv6_contiguous_zeros}    ${test_prefix_length}  ${ipv6_zero_compressed}
    Static       ${1}   ${ipv6_contiguous_zeros}    ${test_prefix_length}  ${ipv6_zero_compressed}
    SLAAC        ${2}   ${ipv6_contiguous_zeros}    ${test_prefix_length}  ${ipv6_zero_compressed}
    Static       ${2}   ${ipv6_contiguous_zeros}    ${test_prefix_length}  ${ipv6_zero_compressed}


Install Multiple CA Certificates Via IPv6 And Verify
    [Documentation]  Install multiple CA certificates by logging from SLAAC/Static IPv6 on eth0/eth1 and verify.
    [Tags]  Install_Multiple_CA_Certificates_Via_IPv6_And_Verify
    [Template]  Install Multiple CA Certificates From IPv6 Address
    [Teardown]  Cleanup All CA Certificates Via IPv6

    # Address_type  channel_number  certificate_count
    SLAAC           ${1}            ${CA_CERTIFICATES_COUNT}
    Static          ${1}            ${CA_CERTIFICATES_COUNT}
    SLAAC           ${2}            ${CA_CERTIFICATES_COUNT}
    Static          ${2}            ${CA_CERTIFICATES_COUNT}


Replace CA Certificate Via IPv6 And Verify
    [Documentation]  Replace CA certificate by logging from SLAAC/Static IPv6 on eth0/eth1 and verify.
    [Tags]  Replace_CA_Certificate_Via_IPv6_And_Verify
    [Template]  Replace CA Certificate From IPv6 Address
    [Teardown]  Cleanup All CA Certificates Via IPv6

    # Address_type  channel_number
    SLAAC           ${1}
    Static          ${1}
    SLAAC           ${2}
    Static          ${2}


Install LDAP Certificate Via IPv6 And Verify
    [Documentation]  Install LDAP (client) certificate by logging from SLAAC/Static IPv6 on eth0/eth1 and verify.
    [Tags]  Install_LDAP_Certificate_Via_IPv6_And_Verify
    [Template]  Install LDAP Certificate From IPv6 Address

    # Address_type  channel_number
    SLAAC           ${1}
    Static          ${1}
    SLAAC           ${2}
    Static          ${2}


Replace LDAP Certificate Via IPv6 And Verify
    [Documentation]  Replace LDAP (client) certificate by logging from SLAAC/Static IPv6 on eth0/eth1 and verify.
    [Tags]  Replace_LDAP_Certificate_Via_IPv6_And_Verify
    [Template]  Replace LDAP Certificate From IPv6 Address

    # Address_type  channel_number
    SLAAC           ${1}
    Static          ${1}
    SLAAC           ${2}
    Static          ${2}


Verify IPv4 And IPv6 Coexistence And Redfish Access On Eth0
    [Documentation]  Verify co-existence of various IPv4 and IPv6 address configurations on eth0
    ...              and verify Redfish is accessible on configured addresses.
    ...              Tests combinations of Static/DHCPv4 with Static/SLAAC/DHCPv6/LinkLocal IPv6.
    [Tags]  Verify_IPv4_And_IPv6_Coexistence_And_Redfish_Access_On_Eth0
    [Setup]  Save Initial Network Configuration
    [Teardown]  Test Teardown Execution
    [Template]  Configure IPv4 IPv6 Combination And Verify Redfish Access

    # ipv4_type  ipv6_type1    ipv6_type2
    Static       Static        SLAAC
    Static       Static        ${EMPTY}
    Static       SLAAC         ${EMPTY}
    Static       DHCPv6        ${EMPTY}
    Static       LinkLocal     ${EMPTY}
    DHCPv4       Static        SLAAC
    DHCPv4       Static        ${EMPTY}
    DHCPv4       SLAAC         ${EMPTY}
    DHCPv4       DHCPv6        ${EMPTY}
    DHCPv4       LinkLocal     ${EMPTY}


Verify Eth0 Static And Eth1 DHCPv4 Then Add IPv6 On Both Interfaces
    [Documentation]  Verify eth0 has static IPv4 and eth1 has DHCPv4 (enabling it if
    ...  not already). Add a static IPv6 address on both eth0 and eth1, verify the
    ...  IPv6 origins are present. Confirm IPv4 state is intact after IPv6 addition.
    ...  Teardown restores eth1 to its original state.
    [Tags]  Verify_Eth0_Static_And_Eth1_DHCPv4_Then_Add_IPv6_On_Both_Interfaces
    [Setup]  Setup Eth0 Static Eth1 DHCPv4
    [Teardown]  Teardown Eth0 Static Eth1 DHCPv4

    # Add static IPv6 on each interface to exercise dual-stack config.
    Configure IPv6 Address On BMC
    ...  ${test_ipv6_addr}  ${test_prefix_length}  ${None}  ${1}
    Configure IPv6 Address On BMC
    ...  ${test_ipv6_addr1}  ${test_prefix_length}  ${None}  ${2}

    # Verify that both interfaces report the newly added address as Static origin.
    Get Address Origin List And Address For Type  Static  ${1}
    Get Address Origin List And Address For Type  Static  ${2}

    # Verify that adding IPv6 did not disturb the pre-existing IPv4 configuration.
    Verify Static IPv4 Functionality  ${1}
    Verify DHCPv4 Functionality On Eth1


Verify SSH Access For Service User Via Static IPv6 On Eth1
    [Documentation]  SSH to static IPv6 address on eth1 (channel 2) via service user
    ...  on port 22 and verify the connection is allowed.
    [Tags]  Verify_SSH_Access_For_Service_User_Via_Static_IPv6_On_Eth1
    [Setup]  Enable SSH Protocol  ${True}

    @{_}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  Static  ${2}

    Wait For IPv6 Host To Ping  ${ipv6_addr}

    # Verify service user (Root role) SSH login to the static IPv6 address on eth1 is allowed.
    Check SSH Login Based On Role  ${OPENBMC_USERNAME}  Root  22  ${ipv6_addr}


Disable SSH Protocol Via IPv6 And Verify
    [Documentation]  Disable SSH via SLAAC and Static IPv6 sessions on both interfaces
    ...    and verify SSH does not work via IPv4 or IPv6.
    [Tags]  Disable_SSH_Protocol_Via_IPv6_And_Verify
    [Setup]  Check And Enable SSH Via IPv6  SLAAC  ${1}
    [Teardown]  Run Keywords
    ...  Enable SSH Protocol  ${initial_ssh_state}
    ...  AND  Test Teardown Execution
    [Template]  Disable SSH Via IPv6 And Verify SSH Does Not Work Via IPv4 And IPv6

    # ipv6_address_type  channel_number
    SLAAC                ${1}
    Static               ${1}
    SLAAC                ${2}
    Static               ${2}


Verify DHCPv4 Toggle On Other Ethernet Interface Via IPv6
    [Documentation]  Log in via the static/SLAAC IPv6 address of eth0/eth1, enable DHCPv4 on the
    ...    other interface and verify DHCPv4 is enabled only on the other interface.
    [Tags]  Verify_DHCPv4_Toggle_On_Other_Ethernet_Interface_Via_IPv6
    [Template]  Verify DHCPv4 Toggle On Other Ethernet Interface Via IPv6

    # ipv6_address_type  channel_number
    Static               ${1}
    SLAAC                ${1}
    Static               ${2}
    SLAAC                ${2}


Verify DHCPv4 Functionality In Presence Of Static IPv6 Via SLAAC On Eth0
    [Documentation]  Log in via the SLAAC address of eth1, add a static IPv6 address on eth0
    ...    and verify the DHCPv4 enabled flag is set and the static IPv6 address is present.
    [Tags]  Verify_DHCPv4_Functionality_Static_IPv6_Via_SLAAC_Eth0
    [Teardown]  Run Keywords
    ...  Restore Interfaces To Initial State  ${restore}
    ...  AND  Test Teardown Execution

    Verify DHCPv4 Functionality With Static IPv6 Via SLAAC  ${1}  ${test_ipv6_addr}


Verify DHCPv4 Functionality In Presence Of Static IPv6 Via SLAAC On Eth1
    [Documentation]  Log in via the SLAAC address of eth0, add a static IPv6 address on eth1
    ...    and verify the DHCPv4 enabled flag is set and the static IPv6 address is present.
    [Tags]  Verify_DHCPv4_Functionality_Static_IPv6_Via_SLAAC_Eth1
    [Teardown]  Run Keywords
    ...  Restore Interfaces To Initial State  ${restore}
    ...  AND  Test Teardown Execution

    Verify DHCPv4 Functionality With Static IPv6 Via SLAAC  ${2}  ${test_ipv6_addr1}


*** Keywords ***

Suite Setup Execution
    [Documentation]  Do suite setup execution.

    Redfish.Login
    ${active_channel_config}=  Get Active Channel Config
    Set Suite Variable  ${active_channel_config}
    ${ethernet_interface}=  Set Variable  ${active_channel_config['${CHANNEL_NUMBER}']['name']}
    Set Suite Variable  ${ethernet_interface}
    ${test_gateway}=  Get BMC Default Gateway
    Set Suite Variable  ${test_gateway}


Test Teardown Execution
    [Documentation]  Test teardown execution.

    FFDC On Test Case Fail
    Run Keyword And Ignore Error  RedfishIPv6.Logout


Suite Teardown Execution
    [Documentation]  Suite teardown execution.

    Redfish.Logout


Wait For IPv6 Host To Ping
    [Documentation]  Verify that the IPv6 host responds successfully to ping.
    [Arguments]  ${host}  ${timeout}=${OPENBMC_REBOOT_TIMEOUT}sec
    ...          ${interval}=5 sec  ${expected_rc}=${0}
    # Description of argument(s):
    # host         The IPv6 address of the host to ping.
    # timeout      Maximum time to wait for the host to respond to ping.
    # interval     Time to wait between ping attempts.
    # expected_rc  Expected return code of ping command.
    Wait Until Keyword Succeeds  ${timeout}  ${interval}  Ping Host Over IPv6  ${host}  ${expected_rc}


Ping Host Over IPv6
    [Documentation]  Ping6 the given host.
    [Arguments]     ${host}  ${expected_rc}=${0}
    # Description of argument(s):
    # host           IPv6 address of the host to ping.
    # expected_rc    Expected return code of ping command.
    Should Not Be Empty    ${host}   msg=No host provided.
    ${rc}   ${output}=     Run And Return RC And Output    ping6 -c 4 ${host}
    Log     RC: ${rc}\nOutput:\n${output}
    Should Be Equal     ${rc}   ${expected_rc}


Check IPv6 Connectivity
    [Documentation]  Check ping6 status and verify.
    [Arguments]  ${OPENBMC_HOST_IPv6}

    # Description of argument(s):
    # OPENBMC_HOST_IPv6   IPv6 address to check connectivity.

    Open Connection And Log In  ${SERVER_USERNAME}  ${SERVER_PASSWORD}  host=${SERVER_IPv6}
    Wait For IPv6 Host To Ping  ${OPENBMC_HOST_IPv6}  30 secs


Verify SSH Connection Via IPv6
    [Documentation]  Verify connectivity to the IPv6 host via SSH.
    [Arguments]  ${OPENBMC_HOST_IPv6}

    # Description of argument(s):
    # OPENBMC_HOST_IPv6   IPv6 address to check connectivity.

    IF  '${SERVER_USERNAME}' == '${EMPTY}'
        SSHLibrary.Open Connection  ${OPENBMC_HOST_IPv6}
        SSHLibrary.Login  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}
    ELSE
        Open Connection And Log In  ${SERVER_USERNAME}  ${SERVER_PASSWORD}  host=${SERVER_IPv6}  alias=IPv6Conn
        SSHLibrary.Open Connection  ${OPENBMC_HOST_IPv6}
        SSHLibrary.Login  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}  jumphost_index_or_alias=IPv6Conn
    END


Set SSH Protocol Using IPv6 Session And Verify
    [Documentation]  Enable or disable SSH protocol via IPv6 and verify.
    [Arguments]  ${enable_value}=${True}

    # Description of argument(s}:
    # enable_value  Enable or disable SSH, e.g. (true, false).

    ${ssh_state}=  Create Dictionary  ProtocolEnabled=${enable_value}
    ${data}=  Create Dictionary  SSH=${ssh_state}

    RedfishIPv6.Login
    RedfishIPv6.Patch  ${REDFISH_NW_PROTOCOL_URI}  body=&{data}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

    # Wait for new values to take effect.
    Sleep  30s

    # Verify SSH Protocol State Via IPv6
    ${resp}=  RedfishIPv6.Get  ${REDFISH_NW_PROTOCOL_URI}
    Should Be Equal As Strings  ${resp.dict['SSH']['ProtocolEnabled']}  ${enable_value}
    ...  msg=Protocol states are not matching.


Get IPv6 Address And Verify Connectivity
    [Documentation]  Get IPv6 address and verify connectivity.
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    IF  '${SERVER_USERNAME}' != '${EMPTY}'
        Check IPv6 Connectivity  ${ipv6_addr}
    ELSE
        Wait For IPv6 Host To Ping  ${ipv6_addr}
    END
    Verify SSH Connection Via IPv6  ${ipv6_addr}

Disable Or Enable DHCP On Eth1 From IPv6 Address
    [Documentation]  Disable Or Enable DHCP On Eth1 From IPv6 Address
    [Arguments]  ${ipv6_address_type}  ${channel_number}  ${DHCP_state}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).
    # DHCP_state  Enable or Disable DHCP

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    Set DHCPEnabled To Enable Or Disable  ${DHCP_state}  eth1  Version=IPv6
    ${DHCPEnabled}=  Get IPv4 DHCP Enabled Status  ${2}
    IF  '${DHCP_state}' == 'True'
        Should Be Equal  ${DHCPEnabled}  ${True}
    ELSE
        Should Be Equal  ${DHCPEnabled}  ${False}
    END
    Wait For Host To Ping  ${OPENBMC_HOST}  ${NETWORK_TIMEOUT}


Configure IPv4 Address From IPv6 And Verify
    [Documentation]  Configure IPv4 address from IPv6 and verify.
    [Arguments]   ${ipv6_address_type}  ${channel_number}  ${test_ipv4_addr}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).
    # test_ipv4_addr     IPv4 address to add.

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    ${test_gateway}=  Get BMC Default Gateway
    Add IP Address  ${test_ipv4_addr}  ${test_subnet_mask}  ${test_gateway}  version=IPv6


Configure Static IPv6 Address From Different IPv6 Assigning Methods
    [Documentation]  Configure static IPv6 on both interfaces by logging
    ...    in from different IPv6 address.
    [Arguments]  ${ipv6_address_type}  ${channel_number}
    [Teardown]  Run Keywords
    ...    Delete IPv6 Address  ${test_ipv6_addr}  ${1}  Version=IPv6
    ...    AND  Delete IPv6 Address  ${test_ipv6_addr1}  ${2}  Version=IPv6
    ...    AND  Test Teardown Execution

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    Configure IPv6 Address On BMC  ${test_ipv6_addr}  ${test_prefix_length}  Version=IPv6
    Configure IPv6 Address On BMC  ${test_ipv6_addr1}  ${test_prefix_length}
    ...    channel_number=${2}  Version=IPv6


Modify IPv4 Address From IPv6 Address
    [Documentation]  Modify IPv4 address from IPv6 address.
    [Arguments]  ${ipv6_address_type}  ${channel_number}  ${test_ipv4_addr}
    [Teardown]  Delete IP Address  ${test_ipv4_addr1}  version=IPv6

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    ${test_gateway}=  Get BMC Default Gateway
    Add IP Address  ${test_ipv4_addr}  ${test_subnet_mask}  ${test_gateway}  version=IPv6
    Update IP Address  ${test_ipv4_addr}  ${test_ipv4_addr1}  ${test_subnet_mask}  ${test_gateway}  version=IPv6


Modify IPv6 Address From IPv6 Address
    [Documentation]  Modify IPv6 address from IPv6 address.
    [Arguments]  ${ipv6_address_type}  ${channel_number}  ${test_ipv6_addr}
    [Teardown]  Delete IPv6 Address  ${test_ipv6_addr1}  Version=IPv6

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).
    # test_ipv6_addr     IPv4 address parameter (not used in IPv6 modification).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    Configure IPv6 Address On BMC  ${test_ipv6_addr}  ${test_prefix_length}  Version=IPv6
    Modify IPv6 Address  ${test_ipv6_addr}  ${test_ipv6_addr1}  ${test_prefix_length}  version=IPv6


Configure IPv6 Address In Different IPv6 Modes And Verify Ping
    [Documentation]  Configure slaac/static IPv6 addresses in different IPv6 modes
    ...    and verify ping
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number      Ethernet channel number, 1(eth0) or 2(eth1).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    IF  '${ipv6_address_type}' == 'Static'
        Set SLAAC Configuration State And Verify  ${True}
        @{ipv6_addressorigin_list}  ${ipv6_addr}=
        ...  Get Address Origin List And Address For Type  SLAAC  ${channel_number}
    ELSE
        @{ipv6_addressorigin_list}  ${ipv6_addr}=
        ...  Get Address Origin List And Address For Type  Static  ${channel_number}
        Configure IPv6 Address On BMC  ${test_ipv6_addr}  ${test_prefix_length}  Version=IPv6
    END
    Wait For Host To Ping  ${OPENBMC_HOST}  ${NETWORK_TIMEOUT}
    Wait For IPv6 Host To Ping  ${ipv6_addr}


Verify Static IPv4 Functionality In Presence Of IPv6 Address
    [Documentation]  Verify static IPv4 functionality on both interfaces in
    ...    presence of IPv6 address by logging in from slaac/static IPv6 address
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    Verify Static IPv4 Functionality  ${channel_number}


Delete IPv4 Address From IPv6 And Verify
    [Documentation]  Delete IPv4 address from IPv6 and verify.
    [Arguments]   ${ipv6_address_type}  ${channel_number}  ${test_ipv4_addr}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).
    # test_ipv4_addr     IPv4 address to add.

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    IF  '${ipv6_address_type}' == 'Static'
        Delete IP Address  ${test_ipv4_addr}  version=IPv6
    ELSE
        Delete IP Address  ${test_ipv4_addr1}  version=IPv6
    END


Verify Redfish Operations For IPV6 Address
    [Documentation]  Verify redfish operations are working for IPv6 addresses.
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    # Verify Redfish GET operation is working.
    ${resp}=  RedfishIPv6.Get  ${REDFISH_NW_ETH_IFACE}eth0
    Should Be Equal As Strings  ${resp.status}  ${HTTP_OK}

    # Verify Redfish Patch operation is working.
    ${resp}=  RedfishIPv6.Patch  ${REDFISH_NW_ETH_IFACE}${ethernet_interface}
    ...  body={'StaticNameServers': 10.5.5.5}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

    # Verify Redfish Post operation is working.
    ${snmp_mgr_data}=  Create Dictionary  Destination=snmp://${SNMP_MGR_IP}:${SNMP_DEFAULT_PORT}
    ...  SubscriptionType=SNMPTrap  Protocol=SNMPv2c
    RedfishIPv6.Post  /redfish/v1/EventService/Subscriptions  body=&{snmp_mgr_data}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT},${HTTP_CREATED}]

    # Verify Redfish Put operation is rejected.
    VAR  &{put_body}  IPv6StaticAddresses=@{EMPTY}
    RedfishIPv6.Put  ${REDFISH_NW_ETH_IFACE}${ethernet_interface}  body=&{put_body}
    ...  valid_status_codes=[${HTTP_METHOD_NOT_ALLOWED}]

    Delete SNMP Manager Via Redfish  ${SNMP_MGR_IP}  ${SNMP_DEFAULT_PORT}  version=IPv6


Check Telnet Connection Is Blocked
    [Documentation]  Verify that telnet connection to BMC is blocked and returns an error.
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number      Ethernet channel number, 1(eth0) or 2(eth1).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}

    # Attempt to establish telnet connection and verify it fails.
    ${status}=  Run Keyword And Return Status
    ...  Telnet.Open Connection  ${ipv6_addr}  port=23  timeout=10s  prompt=#

    Should Be Equal As Strings  ${status}  False
    ...  msg=Telnet connection succeeded when it should be blocked.


Enable Or Disable IPMI Via IPv6 And Verify It Works For Both IP Versions
    [Documentation]  Enable or Disable IPMI via IPv6 and verify IPMI works for both IPv4 and IPv6.
    [Arguments]  ${ipv6_address_type}  ${channel_number}  ${enable_value}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number      Ethernet channel number, 1(eth0) or 2(eth1).
    # enable_value        Enable or disable IPMI, e.g. (true, false).

    # Get IPv6 address.
    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type
    ...  ${ipv6_address_type}  ${channel_number}

    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    # Enable or Disable IPMI.
    Enable IPMI Protocol  ${enable_value}

    # Verify protocol state via Redfish.
    Verify IPMI Protocol State  ${enable_value}

    IF  '${enable_value}' == '${True}'
      # IPMI should work for IPv4 address as well as IPv6 address.
      Verify IPMI Works  lan print
      Verify IPMI Works  lan print  ${ipv6_addr}
    ELSE
      # IPMI should NOT work for IPv4 address as well as IPv6 address.
      Verify IPMI Does Not Work  ${ipv6_addr}
    END


Verify IPMI Does Not Work
    [Documentation]  Verifying IPMI does not work when disabled.
    [Arguments]  ${ipv6_addr}

    # Description of argument(s):
    # ipv6_addr   IPv6 address(slaac/static).

    ${status_v4}=  Run Keyword And Return Status
    ...  Verify IPMI Works  lan print

    ${status_v6}=  Run Keyword And Return Status
    ...  Verify IPMI Works  lan print  ${ipv6_addr}

    Should Be Equal As Strings  ${status_v4}  False
    Should Be Equal As Strings  ${status_v6}  False


Verify Eth1 DHCPv4 Functionality In Presence Of IPv6 Address
    [Documentation]  Verify eth1 DHCPv4 functionality in presence of IPv6 address by logging in
    ...    from slaac/static IPv6 address.
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number      Ethernet channel number, 1(eth0) or 2(eth1).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    Verify DHCPv4 Functionality On Eth1


Configure And Verify SNMP Manager Via IPv6
    [Documentation]  Configure SNMP manager on BMC via IPv6 using the given manager address
    ...    (IPv4 address or FQDN) and verify that the SNMP trap is sent successfully.
    [Arguments]  ${snmp_manager}  ${ipv6_address_type}  ${channel_number}
    [Teardown]  Run Keywords
    ...  Delete SNMP Manager Via Redfish  ${snmp_manager}  ${SNMP_DEFAULT_PORT}
    ...  AND  Test Teardown Execution

    # Description of argument(s):
    # snmp_manager        SNMP manager address: IPv4 address or FQDN.
    # ipv6_address_type   Type of IPv6 address to connect with (Static/SLAAC).
    # channel_number      Ethernet channel number, 1(eth0) or 2(eth1).

    # Get the IPv6 address for the specified type and channel.
    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}

    # Connect to BMC using the IPv6 address.
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    # Configure SNMP manager on BMC via the IPv6 session.
    Configure SNMP Manager Via Redfish  ${snmp_manager}  ${SNMP_DEFAULT_PORT}  ${HTTP_CREATED}

    # Verify SNMP manager is configured on BMC.
    Verify SNMP Manager Configured On BMC  ${snmp_manager}  ${SNMP_DEFAULT_PORT}

    # Verify SNMP functionality by generating an error and checking the trap.
    Start SNMP Manager
    Generate Error On BMC And Verify Trap  ${CMD_INTERNAL_FAILURE}
    ...  ${SNMP_TRAP_BMC_INTERNAL_FAILURE}  ${snmp_manager}  ${SNMP_DEFAULT_PORT}

    # Stop SNMP manager process.
    SSHLibrary.Switch Connection  snmp_server
    SSHLibrary.Execute Command  sudo killall snmptrapd


Configure Invalid Static IPv6 From IPv6 Address And Verify
    [Documentation]  Configure invalid static IPv6 address on eth0/eth1 from
    ...    slaac/static IPv6 address and verify it fails.
    [Arguments]  ${ipv6_address_type}  ${channel_number}  ${invalid_ipv6}  ${prefix_length}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number      Ethernet channel number, 1(eth0) or 2(eth1).
    # invalid_ipv6        Invalid IPv6 address to configure.
    # prefix_length       Prefix length for the IPv6 address.

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login
    Configure IPv6 Address On BMC  ${invalid_ipv6}  ${prefix_length}
    ...  valid_status_codes=[${HTTP_BAD_REQUEST}]  Version=IPv6


SSH To Non Service And Admin User Via IPv6
    [Documentation]  Check if SSH connection works via different users via IPv6.
    [Arguments]  ${ipv6_address_type}  ${channel_number}  ${username}  ${role}  ${port}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number      Ethernet channel number, 1(eth0) or 2(eth1).
    # username            Username to be used to check login. (e.g. admin or read_only).
    # role                role assigned to the user(e.g. Administrator or ReadOnly or Root).
    # port                Network port used for SSH login (e.g. 22 or 2200).

    # Get IPv6 address.
    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type
    ...  ${ipv6_address_type}  ${channel_number}

    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    Enable SSH Protocol  ${True}
    Check SSH Login Based On Role  ${username}  ${role}  ${port}  ${ipv6_addr}


Configure And Verify NTP Over IPv6
    [Documentation]  Configure NTP server configuration from slaac/static
    ...    IPv6 address on eth0/eth1 and verify.
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address(slaac/static).
    # channel_number      Ethernet channel number, 1(eth0) or 2(eth1).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    RedfishIPv6.Patch  ${REDFISH_NW_PROTOCOL_URI}
    ...  body={'NTP': {'ProtocolEnabled': ${True}, 'NTPServers': ['${ntp_server_1}']}}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

    # Verify the NTP server IPv4 address is populated.
    ${ntp_conf}=  RedfishIPv6.Get Properties  ${REDFISH_NW_PROTOCOL_URI}
    Should Contain  ${ntp_conf['NTP']['NTPServers']}  ${ntp_server_1}
    ...  msg=NTP server value ${ntp_server_1} not stored.

    # Verify the NTP server protocol is enabled in NTP server configuration.
    Valid Value  ntp_conf['NTP']['ProtocolEnabled']  valid_values=[True]


Configure LDAP Using IPv6 Address And Verify Login
    [Documentation]  Configure LDAP using IPv6 address and verify LDAP user login.
    [Arguments]  ${ipv6_address_type}  ${channel_number}
    ...          ${ldap_server_uri}=${LDAP_SERVER_URI}

    # Description of argument(s):
    # ipv6_address_type  Type of IPv6 address (SLAAC/Static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).
    # ldap_server_uri    LDAP server URI (e.g. ldap://XX.XX.XX.XX or ldap://hostname.example.com).
    #                    Defaults to ${LDAP_SERVER_URI} (IP-based). Pass an FQDN URI for FQDN tests.

    # Get the IPv6 address for the specified type and channel.
    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    # Configure LDAP server using IPv6 connection.
    Create LDAP Configuration  ldap_server_uri=${ldap_server_uri}  version=IPv6

    # Configure LDAP user role and group via IPv6.
    Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  ${GROUP_PRIVILEGE}  ${GROUP_NAME}  version=IPv6
    RedfishIPv6.Logout

    # Verify LDAP user can login via IPv6.
    ${status}=  Run Keyword And Return Status
    ...  RedfishIPv6.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Should Be Equal As Strings  ${status}  True
    ...  msg=LDAP user login failed via IPv6 ${ipv6_address_type} address on channel ${channel_number}.

    # Verify LDAP user session is active by accessing AccountService.
    ${resp}=  RedfishIPv6.Get  ${REDFISH_BASE_URI}AccountService
    Should Be True  ${resp.status} == 200
    ...  msg=Failed to access AccountService with LDAP user via IPv6.

    # Verify LDAP configuration is present.
    ${ldap_config}=  RedfishIPv6.Get Attribute  ${REDFISH_BASE_URI}AccountService
    ...  ${LDAP_TYPE}  default=${EMPTY}
    Should Not Be Empty  ${ldap_config}
    ...  msg=LDAP configuration not found after LDAP user login test.

    # Verify LDAP service is enabled.
    Should Be True  ${ldap_config['ServiceEnabled']} == ${True}
    ...  msg=LDAP service not enabled after configuration via IPv6.
    RedfishIPv6.Logout
    Verify SSH Connection Via IPv6  ${ipv6_addr}


Enable SSH Protocol Via IPv6 Address And Verify
    [Documentation]  Enable SSH protocol via IPv6 address and verify.
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type   Type of IPv6 address (SLAAC or Static).
    # channel_number      Ethernet channel number: 1 (eth0) or 2 (eth1).

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    Set SSH Protocol Using IPv6 Session And Verify  ${True}
    Verify SSH Login And Commands Work
    Verify SSH Connection Via IPv6  ${ipv6_addr}


Configure IPv6 Address From IPv6 Session
    [Documentation]  Configure IPv6 address by logging in from static/SLAAC IPv6
    ...  address on both interfaces and verify it is configured in expected
    ...  normalized (leading zeros, zero compression) format.
    [Arguments]  ${ipv6_address_type}  ${channel_number}  ${ipv6_addr}  ${prefix_len}
    ...  ${ipv6_addr_verified}=${None}

    # Description of argument(s):
    # ipv6_address_type    Type of IPv6 address to login from (SLAAC/Static).
    # channel_number       Ethernet channel number, 1(eth0) or 2(eth1).
    # ipv6_addr            IPv6 address to be configured.
    # prefix_len           Prefix length for the IPv6 address.
    # ipv6_addr_verified   Expected normalized IPv6 address format.

    # Get IPv6 address for login session.
    @{ipv6_address_origin_list}  ${login_ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}

    # Establish IPv6 session.
    Connect BMC Using IPv6 Address  ${login_ipv6_addr}
    RedfishIPv6.Login

    # Configure IPv6 address and verify it's configured in expected format.
    Configure IPv6 Address On BMC  ${ipv6_addr}  ${prefix_len}  ${ipv6_addr_verified}
    ...  ${channel_number}  Version=IPv6


Install Multiple CA Certificates From IPv6 Address
    [Documentation]  Install multiple CA certificates by logging from IPv6 address and verify.
    [Arguments]  ${ipv6_address_type}  ${channel_number}  ${cert_count}

    # Description of argument(s):
    # ipv6_address_type  Type of IPv6 address (SLAAC/Static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).
    # cert_count         Number of certificates to install.

    # Get existing IPv6 address from BMC.
    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}

    # Connect to BMC using IPv6.
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    # Get existing CA certificate count from BMC.
    ${cert_list}=  Redfish_Utils.Get Member List  /redfish/v1/Managers/${MANAGER_ID}/Truststore/Certificates
    ${existing_count}=  Get Length  ${cert_list}

    # Install multiple CA certificates.
    FOR  ${INDEX}  IN RANGE  ${existing_count}  ${cert_count}
        TRY
            Install And Verify Certificate Via Redfish  CA  Valid Certificate  ok  ${FALSE}
        EXCEPT
            Log  Failed to install certificate at index ${INDEX}  level=ERROR
            FAIL  Certificate installation failed at index ${INDEX}
        END
    END

    # Verify final certificate count matches expected count.
    ${final_cert_list}=  Redfish_Utils.Get Member List  /redfish/v1/Managers/${MANAGER_ID}/Truststore/Certificates
    ${final_count}=  Get Length  ${final_cert_list}
    Should Be Equal As Integers  ${final_count}  ${cert_count}
    ...  msg=Expected ${cert_count} certificates but found ${final_count}


Replace CA Certificate From IPv6 Address
    [Documentation]  Replace CA certificate by logging from IPv6 address and verify.
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type  Type of IPv6 address (SLAAC/Static).
    # channel_number     Ethernet channel number, 1(eth0) or 2(eth1).

    # Get existing IPv6 address from BMC.
    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}

    # Connect to BMC using IPv6.
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    # Get existing CA certificate list and store initial count.
    ${cert_list}=  Redfish_Utils.Get Member List  /redfish/v1/Managers/${MANAGER_ID}/Truststore/Certificates
    Should Not Be Empty  ${cert_list}  msg=No CA certificates found to replace.
    ${initial_cert_count}=  Get Length  ${cert_list}

    # Replace CA certificate via Redfish.
    TRY
        Replace Certificate Via Redfish  CA  Valid Certificate  ok
    EXCEPT
        Log  Failed to replace CA certificate via IPv6  level=ERROR
        FAIL  Certificate replacement failed
    END

    # Verify certificate count remains the same after replacement.
    ${final_cert_list}=  Redfish_Utils.Get Member List  /redfish/v1/Managers/${MANAGER_ID}/Truststore/Certificates
    ${final_cert_count}=  Get Length  ${final_cert_list}
    Should Be Equal As Integers  ${final_cert_count}  ${initial_cert_count}
    ...  msg=Certificate count changed after replacement: expected ${initial_cert_count}, got ${final_cert_count}


Cleanup All CA Certificates Via IPv6
    [Documentation]  Delete all CA certificates and restore one for other tests.

    Delete All CA Certificate Via Redfish
    Install And Verify Certificate Via Redfish  CA  Valid Certificate  ok  ${FALSE}


Install LDAP Certificate From IPv6 Address
    [Documentation]  Install LDAP (client) certificate by logging from SLAAC/Static IPv6 address and verify.
    [Arguments]  ${ipv6_address_type}  ${channel_number}
    [Teardown]  RedfishIPv6.Logout

    # Description of argument(s):
    # ${ipv6_address_type}  Type of IPv6 address (SLAAC/Static).
    # ${channel_number}     Ethernet channel number, 1(eth0) or 2(eth1).

    # Fail early if certificate file path is not provided.
    Should Not Be Empty  ${LDAP_CLIENT_CERT_FILE}
    ...  msg=LDAP_CLIENT_CERT_FILE must be provided via -v LDAP_CLIENT_CERT_FILE:<path>.

    # Get IPv6 address for the specified type and channel.
    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}

    # Connect to BMC using IPv6 and establish Redfish session.
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    # Only one LDAP client certificate is allowed - delete any existing before install.
    Delete Certificate Via BMC CLI  Client  version=IPv6

    # Read certificate file provided by the user.
    ${bytes}=  OperatingSystem.Get Binary File  ${LDAP_CLIENT_CERT_FILE}
    ${file_data}=  Decode Bytes To String  ${bytes}  UTF-8

    # Install LDAP certificate via Redfish over IPv6 session.
    ${cert_id}=  Install Certificate File On BMC  ${REDFISH_LDAP_CERTIFICATE_URI}  ok  version=IPv6  data=${file_data}
    Log  Installed LDAP certificate id: ${cert_id}

    Sleep  ${certificate_wait_time}s

    # Verify the installed certificate content matches what was uploaded.
    ${bmc_cert_content}=  redfish_utils.Get Attribute
    ...  ${REDFISH_LDAP_CERTIFICATE_URI}/${cert_id}  CertificateString
    Should Contain  ${file_data}  ${bmc_cert_content}
    ...  msg=LDAP certificate content mismatch after install via ${ipv6_address_type} IPv6


Replace LDAP Certificate From IPv6 Address
    [Documentation]  Replace LDAP (client) certificate by logging from SLAAC/Static IPv6 address and verify.
    ...  Installs LDAP_CLIENT_CERT_FILE first, then replaces it with LDAP_CLIENT_CERT_FILE_REPLACE.
    ...  No delete is performed - uses CertificateService.ReplaceCertificate for in-place swap.
    [Arguments]  ${ipv6_address_type}  ${channel_number}
    [Teardown]  RedfishIPv6.Logout

    # Description of argument(s):
    # ${ipv6_address_type}  Type of IPv6 address (SLAAC/Static).
    # ${channel_number}     Ethernet channel number, 1(eth0) or 2(eth1).

    # Fail early if either certificate file path is not provided.
    Should Not Be Empty  ${LDAP_CLIENT_CERT_FILE}
    Should Not Be Empty  ${LDAP_CLIENT_CERT_FILE_REPLACE}

    # Get IPv6 address for the specified type and channel.
    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}

    # Connect to BMC using IPv6 and establish Redfish session.
    Connect BMC Using IPv6 Address  ${ipv6_addr}
    RedfishIPv6.Login

    # Ensure clean state - only one LDAP certificate is allowed at a time.
    Delete Certificate Via BMC CLI  Client  version=IPv6

    # Read and install the first (original) LDAP certificate.
    ${bytes}=  OperatingSystem.Get Binary File  ${LDAP_CLIENT_CERT_FILE}
    ${file_data}=  Decode Bytes To String  ${bytes}  UTF-8
    ${cert_id}=  Install Certificate File On BMC  ${REDFISH_LDAP_CERTIFICATE_URI}  ok  version=IPv6  data=${file_data}

    Log  Installed original LDAP certificate id: ${cert_id}

    Sleep  ${certificate_wait_time}s

    # Read the replacement certificate file provided by the user.
    ${replace_bytes}=  OperatingSystem.Get Binary File  ${LDAP_CLIENT_CERT_FILE_REPLACE}
    ${replace_file_data}=  Decode Bytes To String  ${replace_bytes}  UTF-8

    # Build ReplaceCertificate payload targeting the existing LDAP certificate URI.
    # No delete is needed - ReplaceCertificate swaps the cert in-place.
    VAR  ${certificate_uri}  ${REDFISH_LDAP_CERTIFICATE_URI}/${cert_id}
    VAR  &{certificate_dict}  @odata.id=${certificate_uri}
    VAR  &{payload}  CertificateString=${replace_file_data}
    ...  CertificateType=PEM  CertificateUri=${certificate_dict}

    # POST to ReplaceCertificate action over the IPv6 Redfish session.
    RedfishIPv6.Post
    ...  ${REDFISH_REPLACE_CERTIFICATE_URI}
    ...  body=${payload}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

    Sleep  ${certificate_wait_time}s

    # Verify the BMC now holds the replacement certificate content.
    ${bmc_cert_content}=  redfish_utils.Get Attribute  ${certificate_uri}  CertificateString
    Should Contain  ${replace_file_data}  ${bmc_cert_content}
    ...  msg=BMC LDAP certificate was not replaced with new cert via ${ipv6_address_type} IPv6

    # Verify count is still 1 - replace must not add a new certificate entry.
    ${cert_list}=  Redfish_Utils.Get Member List  ${REDFISH_LDAP_CERTIFICATE_URI}
    ${cert_count}=  Get Length  ${cert_list}
    Should Be Equal As Integers  ${cert_count}  ${1}
    ...  msg=Expected 1 LDAP certificate after replace via ${ipv6_address_type} IPv6


Configure IPv4 IPv6 Combination And Verify Redfish Access
    [Documentation]  Configure specified IPv4 and IPv6 address combination and verify Redfish access.
    ...              Configures the network interface, verifies addresses are present, tests Redfish
    ...              connectivity on configured addresses, then restores original configuration.
    [Arguments]  ${ipv4_config_type}  ${first_ipv6_type}  ${second_ipv6_type}

    # Description of argument(s):
    # ipv4_config_type  Type of IPv4 configuration (Static or DHCPv4).
    # first_ipv6_type   First IPv6 configuration type (Static, SLAAC, DHCPv6, or LinkLocal).
    # second_ipv6_type  Second IPv6 configuration type (SLAAC or ${EMPTY} for none).

    # Make variables available to cleanup keyword at test scope.
    VAR  ${ipv4_config_type}  ${ipv4_config_type}  scope=TEST
    VAR  ${first_ipv6_type}  ${first_ipv6_type}  scope=TEST
    VAR  ${second_ipv6_type}  ${second_ipv6_type}  scope=TEST

    TRY
        # Configure IPv4.
        IF  '${ipv4_config_type}' == 'Static'
            Add IP Address  ${test_ipv4_addr}  ${test_subnet_mask}  ${test_gateway}
        ELSE IF  '${ipv4_config_type}' == 'DHCPv4'
            Set DHCPEnabled To Enable Or Disable  ${True}  eth0
        END

        # Configure first IPv6 type.
        IF  '${first_ipv6_type}' == 'Static'
            Configure IPv6 Address On BMC  ${test_ipv6_addr}  ${test_prefix_length}
        ELSE IF  '${first_ipv6_type}' == 'SLAAC'
            Set SLAAC Configuration State And Verify  ${True}
        ELSE IF  '${first_ipv6_type}' == 'DHCPv6'
            Set And Verify DHCPv6 Property  Enabled
        END

        # Configure second IPv6 type (if provided).
        IF  '${second_ipv6_type}' == 'SLAAC'
            Set SLAAC Configuration State And Verify  ${True}
        END

        # Poll until configured addresses are present.
        Wait Until Keyword Succeeds  2 min  10 sec
        ...  Verify IPv4 And IPv6 Addresses Present  ${ipv4_config_type}  ${first_ipv6_type}  ${second_ipv6_type}

        # Verify Redfish access on configured addresses.
        Verify Redfish Access On Configured Addresses  ${ipv4_config_type}  ${first_ipv6_type}  ${second_ipv6_type}
    FINALLY
        # Cleanup after this combination - restore to original state.
        Restore Network Configuration And Cleanup
    END


Verify IPv4 And IPv6 Addresses Present
    [Documentation]  Verify all configured IPv4 and IPv6 addresses are present.
    [Arguments]  ${ipv4_config_type}  ${first_ipv6_type}  ${second_ipv6_type}

    # Description of argument(s):
    # ipv4_config_type  Type of IPv4 configuration to verify (Static or DHCPv4).
    # first_ipv6_type   First IPv6 configuration type to verify (Static, SLAAC, DHCPv6, or LinkLocal).
    # second_ipv6_type  Second IPv6 configuration type to verify (SLAAC or ${EMPTY} for none).

    @{ipv4_address_origin_list}  ${ipv4_addr_list}=
    ...  Get Address Origin List And IPv4 or IPv6 Address  IPv4Addresses  ${1}
    ${ipv4_origin_list}=  Combine Lists  @{ipv4_address_origin_list}

    @{ipv6_address_origin_list}  ${ipv6_addr_list}=
    ...  Get Address Origin List And IPv4 or IPv6 Address  IPv6Addresses  ${1}
    ${ipv6_origin_list}=  Combine Lists  @{ipv6_address_origin_list}

    # Verify IPv4.
    IF  '${ipv4_config_type}' == 'Static'
        Should Contain  ${ipv4_origin_list}  Static
    ELSE IF  '${ipv4_config_type}' == 'DHCPv4'
        Should Contain  ${ipv4_origin_list}  DHCP
    END

    # Verify IPv6.
    IF  '${first_ipv6_type}' == 'Static'
        Should Contain  ${ipv6_origin_list}  Static
    ELSE IF  '${first_ipv6_type}' == 'SLAAC'
        Should Contain  ${ipv6_origin_list}  SLAAC
    ELSE IF  '${first_ipv6_type}' == 'DHCPv6'
        Should Contain  ${ipv6_origin_list}  DHCPv6
    ELSE IF  '${first_ipv6_type}' == 'LinkLocal'
        Should Contain  ${ipv6_origin_list}  LinkLocal
    END

    IF  '${second_ipv6_type}' == 'SLAAC'
        Should Contain  ${ipv6_origin_list}  SLAAC
    END


Verify Redfish Access On Configured Addresses
    [Documentation]  Verify Redfish accessible on configured addresses.
    ...              Tests baseline IPv4 Redfish access for every combination.
    ...              For Static or SLAAC IPv6, the configured address must exist.
    ...              If that existing IPv6 address is pingable, verify Redfish login on it.
    ...              If it exists but is not pingable, log a warning and skip IPv6 Redfish login validation.
    [Arguments]  ${ipv4_config_type}  ${first_ipv6_type}  ${second_ipv6_type}

    # Description of argument(s):
    # ipv4_config_type  Type of IPv4 configuration (Static or DHCPv4).
    # first_ipv6_type   First IPv6 configuration type (Static, SLAAC, or LinkLocal).
    # second_ipv6_type  Second IPv6 configuration type (SLAAC or ${EMPTY} for none).

    # Test Redfish on Static IPv4 (always available as initial connection).
    ${status}=  Run Keyword And Return Status
    ...  Redfish.Get  ${REDFISH_NW_PROTOCOL_URI}
    Should Be True  ${status}  msg=Redfish not accessible on Static IPv4: ${OPENBMC_HOST}

    # Test Redfish on Static IPv6 if configured.
    IF  '${first_ipv6_type}' == 'Static' or '${second_ipv6_type}' == 'Static'
        @{ipv6_address_origin_list}  ${ipv6_static_addr}=
        ...  Get Address Origin List And Address For Type  Static  ${1}

        # Check if Static IPv6 address is pingable before testing Redfish.
        ${ping_status}=  Run Keyword And Return Status  Ping Host Over IPv6  ${ipv6_static_addr}
        IF  ${ping_status}
            Connect BMC Using IPv6 Address  ${ipv6_static_addr}
            ${status}=  Run Keyword And Return Status  RedfishIPv6.Login
            Should Be True  ${status}  msg=Redfish not accessible on Static IPv6: ${ipv6_static_addr}
            Run Keyword And Ignore Error  RedfishIPv6.Logout
        ELSE
            Log  Static IPv6 address ${ipv6_static_addr} exists but is not pingable, skipping Redfish verification  WARN
        END
    END

    # Test Redfish on SLAAC IPv6 if configured.
    IF  '${first_ipv6_type}' == 'SLAAC' or '${second_ipv6_type}' == 'SLAAC'
        @{ipv6_address_origin_list}  ${ipv6_slaac_addr}=
        ...  Get Address Origin List And Address For Type  SLAAC  ${1}

        # Check if SLAAC IPv6 address is pingable before testing Redfish.
        ${ping_status}=  Run Keyword And Return Status  Ping Host Over IPv6  ${ipv6_slaac_addr}
        IF  ${ping_status}
            Connect BMC Using IPv6 Address  ${ipv6_slaac_addr}
            ${status}=  Run Keyword And Return Status  RedfishIPv6.Login
            Should Be True  ${status}  msg=Redfish not accessible on SLAAC IPv6: ${ipv6_slaac_addr}
            Run Keyword And Ignore Error  RedfishIPv6.Logout
        ELSE
            Log  SLAAC IPv6 address ${ipv6_slaac_addr} exists but is not pingable, skipping Redfish verification  WARN
        END
    END


Save Initial Network Configuration
    [Documentation]  Save initial network configuration for restoration.
    ...              Saves DHCPv4, SLAAC, and DHCPv6 states as test variables.

    # Description:
    # This keyword saves the current state of DHCPv4, SLAAC, and DHCPv6 settings
    # on eth0 so they can be restored after each test iteration.

    # Get initial DHCPv4 state.
    ${dhcp_enabled}=  Get IPv4 DHCP Enabled Status  ${1}
    VAR  ${initial_dhcp_enabled}  ${dhcp_enabled}  scope=TEST

    # Get initial SLAAC state.
    ${slaac_enabled}=  Get IPv6 SLAAC Enabled Status  ${1}
    VAR  ${initial_slaac_enabled}  ${slaac_enabled}  scope=TEST

    # Get initial DHCPv6 state.
    ${dhcpv6_mode}=  Get DHCPv6 Operating Mode  ${1}
    VAR  ${initial_dhcpv6_mode}  ${dhcpv6_mode}  scope=TEST


Restore Network Configuration And Cleanup
    [Documentation]  Restore network configuration to original state and cleanup test artifacts.
    ...              Deletes test IP addresses and restores DHCPv4, SLAAC, and DHCPv6 to original settings.
    ...              Restore failures are logged so they are not silent during template execution.

    # Description:
    # This keyword is called after each template iteration to:
    # 1. Delete test IP addresses added during the test
    # 2. Restore DHCPv4, SLAAC, and DHCPv6 to their original states
    # This ensures each test iteration starts from a clean baseline.

    # Restore DHCPv4 to original state if variable exists.
    ${dhcp_var_exists}=  Run Keyword And Return Status  Variable Should Exist  ${initial_dhcp_enabled}
    IF  ${dhcp_var_exists}
        ${status}  ${msg}=  Run Keyword And Ignore Error
        ...  Set DHCPEnabled To Enable Or Disable  ${initial_dhcp_enabled}  eth0
        Run Keyword If  '${status}' != 'PASS'  Log  Failed to restore DHCPv4 state: ${msg}  WARN
    END

    # Restore SLAAC to original state if variable exists.
    ${slaac_var_exists}=  Run Keyword And Return Status  Variable Should Exist  ${initial_slaac_enabled}
    IF  ${slaac_var_exists}
        ${status}  ${msg}=  Run Keyword And Ignore Error
        ...  Set SLAAC Configuration State And Verify  ${initial_slaac_enabled}
        Run Keyword If  '${status}' != 'PASS'  Log  Failed to restore SLAAC state: ${msg}  WARN
    END

    # Restore DHCPv6 to original state if variable exists.
    ${dhcpv6_var_exists}=  Run Keyword And Return Status  Variable Should Exist  ${initial_dhcpv6_mode}
    IF  ${dhcpv6_var_exists}
        ${status}  ${msg}=  Run Keyword And Ignore Error
        ...  Set And Verify DHCPv6 Property  ${initial_dhcpv6_mode}
        Run Keyword If  '${status}' != 'PASS'  Log  Failed to restore DHCPv6 state: ${msg}  WARN
    END

    Wait Until Keyword Succeeds  2 min  10 sec
    ...  Wait For Host To Ping  ${OPENBMC_HOST}  ${NETWORK_TIMEOUT}

    # Delete test IP addresses only if they were configured as Static.
    IF  '${ipv4_config_type}' == 'Static'
        Run Keyword And Return Status  Delete IP Address  ${test_ipv4_addr}
    END

    IF  '${first_ipv6_type}' == 'Static'
        Run Keyword And Return Status  Delete IPv6 Address  ${test_ipv6_addr}
    END


Setup Eth0 Static Eth1 DHCPv4
    [Documentation]  Verify eth0 has static IPv4 (fail fast if not). Snapshot eth1's
    ...  DHCPv4 flag and static IPv4 entries for teardown, then enable DHCPv4 on
    ...  eth1 if it is not already on.

    # Default True: if Get IPv4 DHCP Enabled Status throws, teardown
    # skips restoration and avoids clobbering an already-DHCP interface.
    VAR  ${eth1_dhcp_original}  ${True}  scope=TEST
    VAR  @{eth1_static_ipv4_original}  scope=TEST

    Verify Static IPv4 Functionality  ${1}

    ${eth1_dhcp_original}=  Get IPv4 DHCP Enabled Status  ${2}
    VAR  ${eth1_dhcp_original}  ${eth1_dhcp_original}  scope=TEST
    @{eth1_static_ipv4_original}=  Get Network Configuration  ${2}
    VAR  @{eth1_static_ipv4_original}  @{eth1_static_ipv4_original}  scope=TEST

    IF  not ${eth1_dhcp_original}
        ${active_channel_config}=  Get Active Channel Config
        ${eth1_interface}=  Set Variable  ${active_channel_config['2']['name']}
        Set DHCPEnabled To Enable Or Disable  True  ${eth1_interface}
        Wait For Host To Ping  ${OPENBMC_HOST}  ${NETWORK_TIMEOUT}
    END


Teardown Eth0 Static Eth1 DHCPv4
    [Documentation]  Remove the test IPv6 addresses, then restore eth1 to exactly
    ...  the DHCPv4 state and static IPv4 addresses that existed before setup ran.
    ...  Calls Test Teardown Execution (FFDC + logout) unconditionally last.

    # Remove test IPv6 addresses; ignore errors if the test failed early.
    Run Keyword And Ignore Error  Delete IPv6 Address  ${test_ipv6_addr}  ${1}
    Run Keyword And Ignore Error  Delete IPv6 Address  ${test_ipv6_addr1}  ${2}

    # Restore eth1 only when setup actually changed it.
    IF  not ${eth1_dhcp_original}
        ${active_channel_config}=  Get Active Channel Config
        Set DHCPEnabled To Enable Or Disable  False  ${active_channel_config['2']['name']}
        # Wait for the interface to settle before re-adding static IPs.
        Wait For Host To Ping  ${OPENBMC_HOST}  ${NETWORK_TIMEOUT}
        FOR  ${ip_entry}  IN  @{eth1_static_ipv4_original}
            # Add IP Address reads ${CHANNEL_NUMBER} from test scope;
            # set to 2 so each patch targets eth1.
            VAR  ${CHANNEL_NUMBER}  ${2}  scope=TEST
            Add IP Address  ${ip_entry['Address']}  ${ip_entry['SubnetMask']}
            ...  ${ip_entry['Gateway']}
        END
        VAR  ${CHANNEL_NUMBER}  ${1}  scope=TEST
    END

    Test Teardown Execution


Check And Enable SSH Via IPv6
    [Documentation]  Read current SSH protocol state and store it as a test-scoped variable.
    ...    If SSH is disabled, enable it via the given IPv6 address type and channel.
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    ${resp}=  Redfish.Get  ${REDFISH_NW_PROTOCOL_URI}
    VAR  ${initial_ssh_state}  ${resp.dict['SSH']['ProtocolEnabled']}  scope=TEST
    IF  not ${initial_ssh_state}
        Enable SSH Protocol Via IPv6 Address And Verify  ${ipv6_address_type}  ${channel_number}
    END


Disable SSH Via IPv6 And Verify SSH Does Not Work Via IPv4 And IPv6
    [Documentation]  Disable SSH via the given IPv6 address type and channel, then verify
    ...    SSH does not work via IPv6 or IPv4.
    [Arguments]  ${ipv6_address_type}  ${channel_number}
    [Teardown]  Run Keywords
    ...  Enable SSH Protocol  ${True}
    ...  AND  Wait Until Keyword Succeeds  60s  5s  Verify SSH Login And Commands Work

    @{ipv6_addressorigin_list}  ${ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Connect BMC Using IPv6 Address  ${ipv6_addr}

    Set SSH Protocol Using IPv6 Session And Verify  ${False}

    ${status_v6}=  Run Keyword And Return Status
    ...  Verify SSH Connection Via IPv6  ${ipv6_addr}
    Should Be Equal As Strings  ${status_v6}  False
    ...  msg=SSH is still reachable via ${ipv6_address_type} IPv6 after disabling SSH.

    ${status_v4}=  Run Keyword And Return Status
    ...  Verify SSH Login And Commands Work
    Should Be Equal As Strings  ${status_v4}  False
    ...  msg=SSH is still reachable via IPv4 after disabling SSH.


Verify DHCPv4 Toggle On Other Ethernet Interface Via IPv6
    [Documentation]  Log in via the given IPv6 address type on the given channel (eth0/eth1),
    ...    enable DHCPv4 on the other interface and verify DHCPv4 is enabled only on the
    ...    other interface. The other interface is restored after every iteration.
    [Arguments]  ${ipv6_address_type}  ${channel_number}
    [Setup]  Setup Static IPv4 On Both Interfaces And IPv6 Login  ${ipv6_address_type}  ${channel_number}
    [Teardown]  Restore Other Interface Static IPv4 Via IPv6

    # Description of argument(s):
    # ipv6_address_type  Type of IPv6 address (Static/SLAAC) used to access the BMC.
    # channel_number     Channel number of the interface used to log in: 1(eth0) or 2(eth1).

    Connect BMC Using IPv6 Address  ${login_ipv6_addr}
    RedfishIPv6.Login

    Set DHCPEnabled To Enable Or Disable  ${True}  ${other_interface}  Version=IPv6

    FOR  ${interface}  ${dhcp_expected}  IN
    ...  ${other_interface}  ${True}  ${login_interface}  ${False}
        ${dhcpv4}=  RedfishIPv6.Get Attribute  ${REDFISH_NW_ETH_IFACE}${interface}  DHCPv4
        Should Be Equal  ${dhcpv4['DHCPEnabled']}  ${dhcp_expected}
        ...  msg=${interface} DHCPv4 enabled status is not ${dhcp_expected}.
    END


Setup Static IPv4 On Both Interfaces And IPv6 Login
    [Documentation]  Skip the test if static IPv4 is not present on both eth0 and eth1. Record the
    ...  static IPv4 addresses of both interfaces and resolve the pingable IPv6 address of the given
    ...  type on the login channel.
    [Arguments]  ${ipv6_address_type}  ${channel_number}

    # Description of argument(s):
    # ipv6_address_type  Type of IPv6 address (Static/SLAAC) used to access the BMC.
    # channel_number     Channel number of the interface used to log in: 1(eth0) or 2(eth1).

    # Teardown restores only when this setup recorded the original configuration.
    VAR  ${restore_needed}  ${False}  scope=TEST

    @{eth0_static_ipv4}=  Get Network Configuration  ${1}
    @{eth1_static_ipv4}=  Get Network Configuration  ${2}
    IF  not $eth0_static_ipv4 or not $eth1_static_ipv4
        Skip  Static IPv4 address is not present on both eth0 and eth1.
    END
    VAR  @{eth0_static_ipv4}  @{eth0_static_ipv4}  scope=TEST
    VAR  @{eth1_static_ipv4}  @{eth1_static_ipv4}  scope=TEST

    # Channel 1 is eth0 and channel 2 is eth1; the other interface is the opposite one.
    IF  ${channel_number} == 1
        VAR  ${login_interface}  ${active_channel_config['1']['name']}  scope=TEST
        VAR  ${other_interface}  ${active_channel_config['2']['name']}  scope=TEST
        VAR  ${other_channel}  ${2}  scope=TEST
    ELSE
        VAR  ${login_interface}  ${active_channel_config['2']['name']}  scope=TEST
        VAR  ${other_interface}  ${active_channel_config['1']['name']}  scope=TEST
        VAR  ${other_channel}  ${1}  scope=TEST
    END
    VAR  ${restore_needed}  ${True}  scope=TEST

    @{origin_list}  ${login_ipv6_addr}=
    ...  Get Address Origin List And Address For Type  ${ipv6_address_type}  ${channel_number}
    Wait For IPv6 Host To Ping  ${login_ipv6_addr}
    VAR  ${login_ipv6_addr}  ${login_ipv6_addr}  scope=TEST


Restore Other Interface Static IPv4 Via IPv6
    [Documentation]  Disable DHCPv4 on the other interface and add back its original static IPv4
    ...  addresses via the IPv6 session, then log out. FFDC and final logout are handled by the
    ...  suite Test Teardown.

    IF  ${restore_needed}
        Run Keyword And Ignore Error
        ...  Set DHCPEnabled To Enable Or Disable  ${False}  ${other_interface}  Version=IPv6
        ${original}=  Set Variable If  ${other_channel} == 1  ${eth0_static_ipv4}  ${eth1_static_ipv4}
        VAR  @{static_list}
        FOR  ${ip}  IN  @{original}
            ${entry}=  Create Dictionary  Address=${ip['Address']}
            ...  SubnetMask=${ip['SubnetMask']}  Gateway=${ip['Gateway']}
            Append To List  ${static_list}  ${entry}
        END
        ${data}=  Create Dictionary  IPv4StaticAddresses=${static_list}
        Run Keyword And Ignore Error  RedfishIPv6.Patch  ${REDFISH_NW_ETH_IFACE}${other_interface}
        ...  body=&{data}  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]

        Run Keyword And Ignore Error  RedfishIPv6.Logout
    END


Verify DHCPv4 Functionality With Static IPv6 Via SLAAC
    [Documentation]  Connect via the SLAAC address of the other interface, add a test static IPv6
    ...  address and enable DHCPv4 on the given interface if it is off, verify DHCPv4 is enabled
    ...  with the static IPv6 present (a DHCP lease is not required), then restore both interfaces
    ...  to their original state. Skipped if the other interface has no SLAAC address.
    [Arguments]  ${channel_number}  ${test_ipv6}

    # Description of argument(s):
    # channel_number  Channel to toggle, 1(eth0) or 2(eth1).
    # test_ipv6       Test static IPv6 address to add to the toggled interface.

    # Stays empty until the snapshot is taken, so teardown does nothing on early failure or skip.
    VAR  &{restore}  scope=TEST

    # Connect via the other interface so the session survives the toggle.
    IF  ${channel_number} == 1  VAR  ${other}  ${2}  ELSE  VAR  ${other}  ${1}
    ${status}  ${slaac}=  Run Keyword And Ignore Error
    ...  Get Address Origin List And Address For Type  SLAAC  ${other}
    IF  '${status}' == 'FAIL'
        Skip If  "does not contain 'SLAAC'" in $slaac  SLAAC address is not available on channel ${other}
        Fail  Could not read the SLAAC address of channel ${other}: ${slaac}
    END
    VAR  ${addr}  ${slaac}[-1]

    Wait For IPv6 Host To Ping  ${addr}
    # The library has suite scope, so use a distinct alias per peer address.
    VAR  ${peer}  PeerRedfish${other}
    Connect BMC Peer Using IPv6 Address  ${addr}  ${peer}

    Run Keyword  ${peer}.Login

    # Snapshot both interfaces before changing anything.
    ${config}=  Get Active Channel Config
    VAR  &{states}
    FOR  ${channel}  IN  1  2
        VAR  ${iface}  ${REDFISH_NW_ETH_IFACE}${config['${channel}']['name']}
        ${state}=  Get Interface State  ${peer}  ${iface}
        Set To Dictionary  ${states}  ${iface}=${state}
    END
    # Publish the snapshot for the teardown (note: no space before "=").
    VAR  &{restore}  states=${states}  addr=${addr}  peer=${peer}  scope=TEST

    # Add the test static IPv6 address (existing entries stay) and enable DHCPv4 if off.
    VAR  ${uri}  ${REDFISH_NW_ETH_IFACE}${config['${channel_number}']['name']}
    VAR  ${initial}  ${states['${uri}']}
    ${ipv6_list}=  Evaluate
    ...  [{} for _ in $initial['ipv6']] + [{'Address': $test_ipv6, 'PrefixLength': int($test_prefix_length)}]
    VAR  @{bodies}  ${{ {'IPv6StaticAddresses': $ipv6_list} }}
    IF  not ${initial['dhcp']}  Append To List  ${bodies}  ${{ {'DHCPv4': {'DHCPEnabled': True}} }}
    FOR  ${body}  IN  @{bodies}
        Patch Interface And Wait  ${peer}  ${uri}  ${body}  ${addr}
    END

    # DHCPv4 is enabled and the static IPv6 address is present.
    ${props}=  Run Keyword  ${peer}.Get Properties  ${uri}
    Should Be True  ${props['DHCPv4']['DHCPEnabled']}  msg=DHCPv4 is not enabled on ${uri}.
    ${ipv6}=  Evaluate  [e['Address'] for e in $props['IPv6StaticAddresses']]
    Should Contain  ${ipv6}  ${test_ipv6}  msg=Static IPv6 ${test_ipv6} not present on ${uri}.


Restore Interfaces To Initial State
    [Documentation]  Restore both interfaces to the snapshot taken by the test, via the IPv6
    ...  session: DHCPv4 flag first, then static IPv4, then static IPv6 addresses. The state is
    ...  re-read between steps. Fails if an interface does not match its snapshot.
    ...  Does nothing if no snapshot was taken.
    [Arguments]  ${restore}

    # Description of argument(s):
    # restore  Dictionary with the interface snapshots (states), the SLAAC address (addr) and
    #          the alias of the Redfish library instance connected to it (peer).

    IF  not $restore  RETURN
    VAR  ${states}  ${restore}[states]
    VAR  ${addr}  ${restore}[addr]
    VAR  ${peer}  ${restore}[peer]

    FOR  ${uri}  ${initial}  IN  &{states}
        # 1. DHCPv4 flag first: enabling DHCPv4 clears static IPv4.
        ${now}=  Get Interface State  ${peer}  ${uri}
        IF  $now['dhcp'] != $initial['dhcp']
            VAR  ${body}  ${{ {'DHCPv4': {'DHCPEnabled': $initial['dhcp']}} }}
            Patch Interface And Wait  ${peer}  ${uri}  ${body}  ${addr}
        END

        # 2. Static IPv4 (re-read, the DHCPv4 step may have changed it).
        ${now}=  Get Interface State  ${peer}  ${uri}
        IF  $now['ipv4'] != $initial['ipv4']
            ${patch}=  Build Static Address Patch  ${now}[ipv4]  ${initial}[ipv4]
            VAR  ${body}  ${{ {'IPv4StaticAddresses': $patch} }}
            Patch Interface And Wait  ${peer}  ${uri}  ${body}  ${addr}
        END

        # 3. Static IPv6.
        ${now}=  Get Interface State  ${peer}  ${uri}
        IF  $now['ipv6'] != $initial['ipv6']
            ${patch}=  Build Static Address Patch  ${now}[ipv6]  ${initial}[ipv6]
            VAR  ${body}  ${{ {'IPv6StaticAddresses': $patch} }}
            Patch Interface And Wait  ${peer}  ${uri}  ${body}  ${addr}
        END

        ${now}=  Get Interface State  ${peer}  ${uri}
        Run Keyword And Continue On Failure
        ...  Should Be Equal  ${now}  ${initial}  msg=${uri} is not back in its initial state.
    END
    Run Keyword And Ignore Error  ${peer}.Logout


Build Static Address Patch
    [Documentation]  Return a Redfish PATCH array that turns the current list of static
    ...  addresses into the initial one, matched by index: {} keeps an unchanged entry, the
    ...  initial entry is written where it differs or is missing, and null deletes extras.
    [Arguments]  ${now}  ${initial}

    # Description of argument(s):
    # now      Current list of static address dictionaries.
    # initial  List of static address dictionaries to get back to.

    VAR  @{patch}
    ${size}=  Evaluate  max(len($now), len($initial))
    FOR  ${i}  IN RANGE  ${size}
        IF  ${i} >= len($initial)
            Append To List  ${patch}  ${None}
        ELSE IF  ${i} < len($now) and $now[${i}] == $initial[${i}]
            Append To List  ${patch}  ${{ {} }}
        ELSE
            Append To List  ${patch}  ${initial}[${i}]
        END
    END
    RETURN  ${patch}


Patch Interface And Wait
    [Documentation]  PATCH an ethernet interface via the IPv6 session and wait until the
    ...  session address answers again.
    [Arguments]  ${peer}  ${uri}  ${body}  ${addr}

    # Description of argument(s):
    # peer  Alias of the Redfish library instance connected via the SLAAC address.
    # uri   Redfish URI of the ethernet interface.
    # body  PATCH body.
    # addr  SLAAC address of the other interface, used to reach the BMC.

    Run Keyword  ${peer}.Patch  ${uri}  body=${body}  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]
    Sleep  ${NETWORK_TIMEOUT}s
    Wait For IPv6 Host To Ping  ${addr}


Get Interface State
    [Documentation]  Return the DHCPv4 flag, static IPv4 and static IPv6 entries of an interface,
    ...  read via the IPv6 session.
    [Arguments]  ${peer}  ${uri}

    # Description of argument(s):
    # peer  Alias of the Redfish library instance connected via the SLAAC address.
    # uri   Redfish URI of the ethernet interface.

    ${props}=  Run Keyword  ${peer}.Get Properties  ${uri}
    ${ipv4}=  Evaluate  [{k: e[k] for k in ('Address', 'SubnetMask', 'Gateway')} for e in $props['IPv4StaticAddresses']]
    ${ipv6}=  Evaluate  [{k: e[k] for k in ('Address', 'PrefixLength')} for e in $props['IPv6StaticAddresses']]
    VAR  &{state}  dhcp=${props['DHCPv4']['DHCPEnabled']}  ipv4=${ipv4}  ipv6=${ipv6}
    RETURN  ${state}


Connect BMC Peer Using IPv6 Address
    [Documentation]  Import bmc_redfish library with custom alias for peer interface.
    [Arguments]  ${OPENBMC_HOST_IPv6}  ${alias}

    # Description of argument(s):
    # OPENBMC_HOST_IPv6  IPv6 address of the BMC.
    # alias              Alias for the imported bmc_redfish library instance.

    Import Library  ${CURDIR}/../../lib/bmc_redfish.py
    ...  https://[${OPENBMC_HOST_IPv6}]:${HTTPS_PORT}
    ...  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}  AS  ${alias}
