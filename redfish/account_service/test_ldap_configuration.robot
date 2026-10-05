*** Settings ***
Documentation    Test Redfish LDAP user configuration.

Library          ../../lib/gen_robot_valid.py
Resource         ../../lib/bmc_redfish_resource.robot
Resource         ../../lib/utils.robot
Resource         ../../lib/openbmc_ffdc.robot
Resource         ../../lib/bmc_network_utils.robot
Resource         ../../lib/bmc_ldap_utils.robot
Resource         ../../lib/bmc_redfish_ipv6_resource.robot

Suite Setup      Suite Setup Execution
Suite Teardown   LDAP Suite Teardown Execution
Test Setup       Redfish.Login
Test Teardown    Run Keywords  Redfish.Login  AND  FFDC On Test Case Fail

Test Tags        Ldap_Configuration

*** Variables ***
${old_ldap_privilege}              Administrator
&{old_account_service}             &{EMPTY}
&{old_ldap_config}                 &{EMPTY}
${hostname}                        ${EMPTY}
${test_ip}                         10.6.6.6
${test_mask}                       255.255.255.0
${test_local_user}                 test_local_user
${local_readonly_user}             local_read_user
${test_user_password}              TestPwd123
${local_readonly_user_password}    ReadOnly@123
${ldap_unreachable_uri}            ldap://192.0.2.1
${ldap_local_admin_user}           ldap_local_admin
${local_admin_password}            TestPwd123
${local_admin_user}                local_admin_user
${local_admin_user_password}       LocalAdmin@123
${service_user}                    service
${ldap_timeout}                    1min
${new_password}                    NewPassword456
# User privileges.
${privilege_admin}                 Administrator
${privilege_readonly}              ReadOnly
# Certificate file paths for secure LDAP (ldaps://). Leave empty for non-secure LDAP.
${LDAP_CA_FILE}                    ${EMPTY}
${LDAP_CLIENT_CERT_FILE}           ${EMPTY}

*** Test Cases ***

Verify LDAP Configuration Created
    [Documentation]  Verify that LDAP configuration created.
    [Tags]  Verify_LDAP_Configuration_Created

    # Call 'Get LDAP Configuration' to verify that LDAP configuration exists.
    Get LDAP Configuration  ${LDAP_TYPE}
    Sleep  ${ldap_timeout}
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Redfish.Logout


Verify Redfish LDAP Service Disable
    [Documentation]  Verify that LDAP is disabled and that LDAP user cannot
    ...  login.
    [Tags]  Verify_Redfish_LDAP_Service_Disable

    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body={'${LDAP_TYPE}': {'ServiceEnabled': ${False}}}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}
    ${resp}=  Run Keyword And Return Status  Redfish.Login  ${LDAP_USER}
    ...  ${LDAP_USER_PASSWORD}
    Should Be Equal  ${resp}  ${False}
    ...  msg=LDAP user was able to login even though the LDAP service was disabled.
    Redfish.Logout
    Redfish.Login
    # Enabling LDAP so that LDAP user works.
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body={'${LDAP_TYPE}': {'ServiceEnabled': ${True}}}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Redfish.Logout


Verify LDAP Login With ServiceEnabled
    [Documentation]  Verify that LDAP Login with ServiceEnabled.
    [Tags]  Verify_LDAP_Login_With_ServiceEnabled

    Disable Other LDAP
    # Actual service enablement.
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body={'${LDAP_TYPE}': {'ServiceEnabled': ${True}}}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}
    # After update, LDAP login.
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Redfish.Logout


Verify LDAP Login With Correct AuthenticationType
    [Documentation]  Verify that LDAP Login with right AuthenticationType.
    [Tags]  Verify_LDAP_Login_With_Correct_AuthenticationType

    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body={'${ldap_type}': {'Authentication': {'AuthenticationType':'UsernameAndPassword'}}}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}
    # After update, LDAP login.
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Redfish.Logout


Verify LDAP Config Update With Incorrect AuthenticationType
    [Documentation]  Verify that invalid AuthenticationType is not updated.
    [Tags]  Verify_LDAP_Config_Update_With_Incorrect_AuthenticationType

    ${body}=  Catenate  {'${ldap_type}': {'Authentication': {'AuthenticationType':'KerberosKeytab'}}}

    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body=${body}  valid_status_codes=[400]


Verify LDAP Login With Correct LDAP URL
    [Documentation]  Verify LDAP Login with right LDAP URL.
    [Tags]  Verify_LDAP_Login_With_Correct_LDAP_URL

    Config LDAP URL  ${LDAP_SERVER_URI}


Verify LDAP Config Update With Incorrect LDAP URL
    [Documentation]  Verify that LDAP Login fails with invalid LDAP URL.
    [Tags]  Verify_LDAP_Config_Update_With_Incorrect_LDAP_URL
    [Teardown]  Run Keywords  Restore LDAP URL  AND
    ...  FFDC On Test Case Fail

    Config LDAP URL  ldap://1.2.3.4/  ${FALSE}


Verify LDAP Config Update With Invalid URL Scheme
    [Documentation]  Verify that configuring a secure LDAP connection with
    ...  an invalid URL scheme "ldapt://" is rejected by the BMC.
    [Tags]  Verify_LDAP_Config_Update_With_Invalid_URL_Scheme
    [Teardown]  Run Keywords  Restore LDAP URL  AND
    ...  FFDC On Test Case Fail

    # Attempt to set an invalid "ldapt://" scheme.
    ${host}=  Evaluate  '${LDAP_SERVER_URI}'.split('//')[-1]
    VAR  ${invalid_uri}  ldapt://${host}
    VAR  ${body}  {'${LDAP_TYPE}': {'ServiceAddresses': ['${invalid_uri}']}}
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body=${body}  valid_status_codes=[${HTTP_BAD_REQUEST}]


Verify LDAP Login With Primary Server
    [Documentation]  Verify that LDAP login works with a backup server configured.
    [Tags]  Verify_LDAP_Login_With_Primary_Server
    [Teardown]  Run Keywords  Restore LDAP URL  AND
    ...  FFDC On Test Case Fail

    ${bad_ldap_server_uri}=  Evaluate  $LDAP_SERVER_URI.split('://', 1)[0] + '://1.2.3.4'
    VAR  @{ldap_server_uris}  ${LDAP_SERVER_URI}  ${bad_ldap_server_uri}
    # Sleep for 10s to avoid quick restarts of LDAP service
    Sleep  10s
    Config LDAP URLs  ${ldap_server_uris}

Verify LDAP Login With Backup Server
    [Documentation]  Verify that LDAP login works with a backup server when the primary server fails.
    [Tags]  Verify_LDAP_Login_With_Backup_Server
    [Teardown]  Run Keywords  Restore LDAP URL  AND
    ...  FFDC On Test Case Fail

    ${bad_ldap_server_uri}=  Evaluate  $LDAP_SERVER_URI.split('://', 1)[0] + '://1.2.3.4'
    VAR  @{ldap_server_uris}  ${bad_ldap_server_uri}  ${LDAP_SERVER_URI}
    # Sleep for 10s to avoid quick restarts of LDAP service
    Sleep  10s
    Config LDAP URLs  ${ldap_server_uris}


Verify LDAP Configuration Exist
    [Documentation]  Verify that LDAP configuration is available.
    [Tags]  Verify_LDAP_Configuration_Exist

    ${resp}=  Redfish.Get Attribute  ${REDFISH_BASE_URI}AccountService
    ...  ${LDAP_TYPE}  default=${EMPTY}
    Should Not Be Empty  ${resp}  msg=LDAP configuration is not defined.


Verify LDAP User Login
    [Documentation]  Verify that LDAP user able to login into BMC.
    [Tags]  Verify_LDAP_User_Login

    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Redfish.Logout


Verify LDAP Service Available
    [Documentation]  Verify that LDAP service is available.
    [Tags]  Verify_LDAP_Service_Available

    @{ldap_configuration}=  Get LDAP Configuration  ${LDAP_TYPE}
    Should Contain  ${ldap_configuration}  LDAPService
    ...  msg=LDAPService is not available.


Verify LDAP Login Works After BMC Reboot
    [Documentation]  Verify that LDAP login works after BMC reboot.
    [Tags]  Verify_LDAP_Login_Works_After_BMC_Reboot

    Redfish OBMC Reboot (off)
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Redfish.Logout


Verify LDAP User With Admin Privilege Able To Do BMC Reboot
    [Documentation]  Verify that LDAP user with administrator privilege able to do BMC reboot.
    [Tags]  Verify_LDAP_User_With_Admin_Privilege_Able_To_Do_BMC_Reboot


    Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  ${GROUP_PRIVILEGE}  ${GROUP_NAME}
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    # With LDAP user and with right privilege trying to do BMC reboot.
    Redfish OBMC Reboot (off)
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Redfish.Logout


Verify LDAP User With Operator Privilege Able To Do Host Poweroff
    [Documentation]  Verify that LDAP user with operator privilege can do host
    ...  power off.
    [Tags]  Verify_LDAP_User_With_Operator_Privilege_Able_To_Do_Host_Poweroff
    [Teardown]  Restore LDAP Privilege

    Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  Operator  ${GROUP_NAME}

    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    # Verify that the LDAP user with operator privilege is able to power the system off.
    Redfish.Post  ${REDFISH_POWER_URI}
    ...  body={'ResetType': 'ForceOff'}   valid_status_codes=[200]
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Redfish.Logout
    Redfish.Login


Verify AccountLockout Attributes Set To Zero By LDAP User
    [Documentation]  Verify that attribute AccountLockoutDuration and
    ...  AccountLockoutThreshold are set to 0 by LDAP user.
    [Teardown]  Run Keywords  Restore AccountLockout Attributes  AND
    ...  FFDC On Test Case Fail
    [Tags]  Verify_AccountLockout_Attributes_Set_To_Zero_By_LDAP_User

    ${old_account_service}=  Redfish.Get Properties
    ...  ${REDFISH_BASE_URI}AccountService
    Rprint Vars  old_account_service

    # Create LDAP user and create session using LDAP user.
    Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  Administrator  ${GROUP_NAME}

    # Clear existing Redfish sessions.
    Redfish.Logout

    # Login using LDAP user.
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}

    # Set Account Lockout attributes using LDAP user.
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body=[('AccountLockoutDuration', 0)]
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body=[('AccountLockoutThreshold', 0)]
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]


Verify LDAP User With Read Privilege Able To Check Inventory
    [Documentation]  Verify that LDAP user with read privilege able to
    ...  read firmware inventory.
    [Tags]  Verify_LDAP_User_With_Read_Privilege_Able_To_Check_Inventory
    [Teardown]  Run Keywords  FFDC On Test Case Fail  AND  Restore LDAP Privilege
    [Template]  Set Read Privilege And Check Firmware Inventory

    ReadOnly


Verify LDAP User With Read Privilege Should Not Do Host Poweron
    [Documentation]  Verify that LDAP user with read privilege should not be
    ...  allowed to power on the host.
    [Tags]  Verify_LDAP_User_With_Read_Privilege_Should_Not_Do_Host_Poweron
    [Teardown]  Run Keywords  FFDC On Test Case Fail  AND  Restore LDAP Privilege
    [Template]  Set Read Privilege And Check Poweron

    ReadOnly


Verify Local User Disable By LDAP User And Enable By Local Admin
    [Documentation]  Create local user from local admin, disable the user using
    ...  LDAP user and then enable via local admin user and verify.
    [Tags]  Verify_Local_User_Disable_By_LDAP_User_And_Enable_By_Local_Admin
    [Setup]  Run Keywords  Redfish.Login  AND
    ...  Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  Administrator  ${GROUP_NAME}
    [Teardown]  Run Keywords  Cleanup Local User And Restore Session  ${test_local_user}  AND
    ...  FFDC On Test Case Fail

    # Create local user with ReadOnly role using local admin credentials.
    Redfish Create User  ${test_local_user}  ${test_user_password}  ReadOnly  ${True}

    # Verify newly created user can login.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}

    # Login with LDAP user having Administrator privilege.
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}

    # Disable the local user account.
    Set User Account Enabled State  ${test_local_user}  ${False}

    # Verify user account is in disabled state.
    Verify User Account Enabled State  ${test_local_user}  ${False}
    ...  msg=User account was not disabled by LDAP user.

    Redfish.Logout

    # Verify disabled user cannot login.
    Verify User Cannot Login  ${test_local_user}  ${test_user_password}

    # Login with local admin to re-enable the user.
    Redfish.Login  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}

    # Enable the local user account.
    Set User Account Enabled State  ${test_local_user}  ${True}

    # Verify user account is in enabled state.
    Verify User Account Enabled State  ${test_local_user}  ${True}
    ...  msg=User account was not enabled by local admin.

    # Verify re-enabled user can login successfully.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}


Update LDAP Group Name And Verify Operations
    [Documentation]  Verify that LDAP group name update and able to do right
    ...  operations.
    [Tags]  Update_LDAP_Group_Name_And_Verify_Operations
    [Template]  Update LDAP Config And Verify Set Host Name
    [Teardown]  Restore LDAP Privilege

    # group_name             group_privilege  valid_status_codes
    ${GROUP_NAME}            Administrator    [${HTTP_OK}, ${HTTP_NO_CONTENT}]
    ${GROUP_NAME}            Operator         [${HTTP_OK}, ${HTTP_NO_CONTENT}]
    ${GROUP_NAME}            ReadOnly         [${HTTP_UNAUTHORIZED}, ${HTTP_FORBIDDEN}]
    Invalid_LDAP_Group_Name  Administrator    [${HTTP_UNAUTHORIZED}, ${HTTP_FORBIDDEN}]
    Invalid_LDAP_Group_Name  Operator         [${HTTP_UNAUTHORIZED}, ${HTTP_FORBIDDEN}]
    Invalid_LDAP_Group_Name  ReadOnly         [${HTTP_UNAUTHORIZED}, ${HTTP_FORBIDDEN}]


Verify LDAP BaseDN Update And LDAP Login
    [Documentation]  Update LDAP BaseDN of LDAP configuration and verify
    ...  that LDAP login works.
    [Tags]  Verify_LDAP_BaseDN_Update_And_LDAP_Login

    ${body}=  Catenate  {'${LDAP_TYPE}': { 'LDAPService': {'SearchSettings':
    ...   {'BaseDistinguishedNames': ['${LDAP_BASE_DN}']}}}}
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService  body=${body}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}
    Redfish Verify LDAP Login


Verify LDAP BindDN Update And LDAP Login
    [Documentation]  Update LDAP BindDN of LDAP configuration and verify
    ...  that LDAP login works.
    [Tags]  Verify_LDAP_BindDN_Update_And_LDAP_Login

    ${body}=  Catenate  {'${LDAP_TYPE}': { 'Authentication':
    ...   {'AuthenticationType':'UsernameAndPassword', 'Username':
    ...  '${LDAP_BIND_DN}'}}}
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService  body=${body}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}
    Redfish Verify LDAP Login


Verify LDAP BindDN Password Update And LDAP Login
    [Documentation]  Update LDAP BindDN password of LDAP configuration and
    ...  verify that LDAP login works.
    [Tags]  Verify_LDAP_BindDN_Password_Update_And_LDAP_Login

    ${body}=  Catenate  {'${LDAP_TYPE}': { 'Authentication':
    ...  {'AuthenticationType':'UsernameAndPassword', 'Password':
    ...  '${LDAP_BIND_DN_PASSWORD}'}}}
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService  body=${body}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}
    Redfish Verify LDAP Login


Verify LDAP Type Update And LDAP Login
    [Documentation]  Update LDAP type of LDAP configuration and verify
    ...  that LDAP login works.
    [Tags]  Verify_LDAP_Type_Update_And_LDAP_Login

    Disable Other LDAP
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body={'${LDAP_TYPE}': {'ServiceEnabled': ${True}}}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}
    Redfish Verify LDAP Login


Verify LDAP Authorization With Null Privilege
    [Documentation]  Verify the failure of LDAP authorization with empty
    ...  privilege.
    [Tags]  Verify_LDAP_Authorization_With_Null_Privilege
    [Teardown]  Restore LDAP Privilege

    Update LDAP Config And Verify Set Host Name  ${GROUP_NAME}  ${EMPTY}
    ...  [${HTTP_FORBIDDEN}]


Verify LDAP Authorization With Invalid Privilege
    [Documentation]  Verify that LDAP user authorization with wrong privilege
    ...  fails.
    [Tags]  Verify_LDAP_Authorization_With_Invalid_Privilege
    [Teardown]  Restore LDAP Privilege

    Update LDAP Config And Verify Set Host Name  ${GROUP_NAME}
    ...  Invalid_Privilege  [${HTTP_FORBIDDEN}]


Verify LDAP Login With Invalid Data
    [Documentation]  Verify that LDAP login with Invalid LDAP data and
    ...  right LDAP user fails.
    [Tags]  Verify_LDAP_Login_With_Invalid_Data
    [Teardown]  Run Keywords  FFDC On Test Case Fail  AND
    ...  Redfish.Login  AND
    ...  Create LDAP Configuration

    Create LDAP Configuration  ${LDAP_TYPE}  Invalid_LDAP_Server_URI
    ...  Invalid_LDAP_BIND_DN  LDAP_BIND_DN_PASSWORD
    ...  Invalid_LDAP_BASE_DN
    Sleep  ${ldap_timeout}
    Redfish Verify LDAP Login  ${False}


Verify LDAP Config Update Rejected Empty BASE DN
    [Documentation]  Verify that LDAP configuration update with an empty
    ...  BASE_DN is rejected by the BMC.
    [Tags]  Verify_LDAP_Config_Update_Rejected_Empty_BASE_DN
    [Teardown]  Run Keywords  Redfish.Login  AND
    ...  FFDC On Test Case Fail  AND
    ...  Create LDAP Configuration

    Create LDAP Configuration  ${LDAP_TYPE}  ${LDAP_SERVER_URI}
    ...  ${LDAP_BIND_DN}  ${LDAP_BIND_DN_PASSWORD}  ${EMPTY}  IPv4
    ...  [${HTTP_BAD_REQUEST}]


Verify LDAP Config Update Reject Empty List BASE DN
    [Documentation]  Verify that LDAP configuration update with an empty
    ...  List BASE_DN is rejected by the BMC.
    [Tags]  Verify_LDAP_Config_Update_Reject_Empty_List_BASE_DN
    [Teardown]  Run Keywords  Redfish.Login  AND
    ...  FFDC On Test Case Fail  AND
    ...  Create LDAP Configuration

    ${payload}=  Catenate  {'${LDAP_TYPE}':
    ...  {'ServiceEnabled': ${True},
    ...   'ServiceAddresses': ['${LDAP_SERVER_URI}'],
    ...   'Authentication':
    ...       {'AuthenticationType': 'UsernameAndPassword',
    ...        'Username':'${LDAP_BIND_DN}',
    ...        'Password': '${LDAP_BIND_DN_PASSWORD}'},
    ...   'LDAPService':
    ...       {'SearchSettings':
    ...           {'BaseDistinguishedNames': []}}}}

    ${resp}=  Redfish.Patch  ${REDFISH_ACCOUNTS_SERVICE_URI}  body=${payload}
    ...  valid_status_codes=[${HTTP_BAD_REQUEST}]
    Should Contain  ${resp.text}  PropertyValueNotInList
    Should Contain  ${resp.text}  BaseDistinguishedNames


Verify LDAP Authentication Without Password
    [Documentation]  Verify that LDAP user authentication without LDAP
    ...  user password fails.
    [Tags]  Verify_LDAP_Authentication_Without_Password
    [Teardown]  Run Keywords  Redfish.Logout  AND  Redfish.Login

    ${status}=  Run Keyword And Return Status  Redfish.Login  ${LDAP_USER}
    Valid Value  status  [${False}]


Verify LDAP Login With Invalid BASE DN
    [Documentation]  Verify that LDAP login with invalid BASE_DN and
    ...  valid LDAP user fails.
    [Tags]  Verify_LDAP_Login_With_Invalid_BASE_DN
    [Teardown]  Run Keywords  FFDC On Test Case Fail  AND
    ...  Redfish.Login  AND
    ...  Create LDAP Configuration

    Create LDAP Configuration  ${LDAP_TYPE}  ${LDAP_SERVER_URI}
    ...  ${LDAP_BIND_DN}  ${LDAP_BIND_DN_PASSWORD}  Invalid_LDAP_BASE_DN
    Sleep  ${ldap_timeout}
    Redfish Verify LDAP Login  ${False}


Verify LDAP Login With Invalid BIND_DN_PASSWORD
    [Documentation]  Verify that LDAP login with invalid BIND_DN_PASSWORD and
    ...  valid LDAP user fails.
    [Tags]  Verify_LDAP_Login_With_Invalid_BIND_DN_PASSWORD
    [Teardown]  Run Keywords  FFDC On Test Case Fail  AND
    ...  Redfish.Login  AND
    ...  Create LDAP Configuration

    Create LDAP Configuration  ${LDAP_TYPE}  ${LDAP_SERVER_URI}
    ...  ${LDAP_BIND_DN}  INVALID_LDAP_BIND_DN_PASSWORD  ${LDAP_BASE_DN}
    Sleep  ${ldap_timeout}
    Redfish Verify LDAP Login  ${False}


Verify LDAP Login With Invalid BASE DN And Invalid BIND DN
    [Documentation]  Verify that LDAP login with invalid BASE_DN and invalid
    ...  BIND_DN and valid LDAP user fails.
    [Tags]  Verify_LDAP_Login_With_Invalid_BASE_DN_And_Invalid_BIND_DN
    [Teardown]  Run Keywords  FFDC On Test Case Fail  AND
    ...  Redfish.Login  AND
    ...  Create LDAP Configuration

    Create LDAP Configuration  ${LDAP_TYPE}  ${LDAP_SERVER_URI}
    ...  INVALID_LDAP_BIND_DN  ${LDAP_BIND_DN_PASSWORD}  INVALID_LDAP_BASE_DN
    Sleep  ${ldap_timeout}
    Redfish Verify LDAP Login  ${False}


Verify Group Name And Group Privilege Able To Modify
    [Documentation]  Verify that LDAP group name and group privilege able to
    ...  modify.
    [Tags]  Verify_Group_Name_And_Group_Privilege_Able_To_Modify
    [Setup]  Update LDAP Configuration With LDAP User Role And Group
    ...  ${LDAP_TYPE}  Operator  ${GROUP_NAME}

    Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  Administrator  ${GROUP_NAME}


Verify LDAP Login With Invalid BIND DN
    [Documentation]  Verify that LDAP login with invalid BIND_DN and
    ...  valid LDAP user fails.
    [Tags]  Verify_LDAP_Login_With_Invalid_BIND_DN
    [Teardown]  Run Keywords  FFDC On Test Case Fail  AND
    ...  Redfish.Login  AND
    ...  Create LDAP Configuration

    Create LDAP Configuration  ${LDAP_TYPE}  ${LDAP_SERVER_URI}
    ...  Invalid_LDAP_BIND_DN  ${LDAP_BIND_DN_PASSWORD}  ${LDAP_BASE_DN}
    Sleep  ${ldap_timeout}
    Redfish Verify LDAP Login  ${False}


Verify LDAP Authentication With Invalid LDAP User
    [Documentation]  Verify that LDAP user authentication for user not exist
    ...  in LDAP server and fails.
    [Tags]  Verify_LDAP_Authentication_With_Invalid_LDAP_User
    [Teardown]  Run Keywords  Redfish.Logout  AND  Redfish.Login

    ${status}=  Run Keyword And Return Status  Redfish.Login  INVALID_LDAP_USER
    ...  ${LDAP_USER_PASSWORD}
    Valid Value  status  [${False}]


Update LDAP User Roles And Verify Host Poweroff Operation
    [Documentation]  Update LDAP user roles and verify host poweroff operation.
    [Tags]  Update_LDAP_User_Roles_And_Verify_Host_Poweroff_Operation
    [Teardown]  Restore LDAP Privilege

    [Template]  Update LDAP User Role And Host Poweroff
    # ldap_type   group_privilege  group_name     valid_status_codes

    # Verify LDAP user with ReadOnly privilege not able to do host poweroff.
    ${LDAP_TYPE}  ReadOnly         ${GROUP_NAME}  ${HTTP_FORBIDDEN}

    # Verify LDAP user with Operator privilege able to do host poweroff.
    ${LDAP_TYPE}  Operator         ${GROUP_NAME}  ${HTTP_OK}

    # Verify LDAP user with Administrator privilege able to do host poweroff.
    ${LDAP_TYPE}  Administrator    ${GROUP_NAME}  [${HTTP_OK},${HTTP_NO_CONTENT}]


Update LDAP User Roles And Verify Host Poweron Operation
    [Documentation]  Update LDAP user roles and verify host poweron operation.
    [Tags]  Update_LDAP_User_Roles_And_Verify_Host_Poweron_Operation
    [Teardown]  Restore LDAP Privilege

    [Template]  Update LDAP User Role And Host Poweron
    # ldap_type   group_privilege  group_name     valid_status_codes

    # Verify LDAP user with ReadOnly privilege not able to do host poweron.
    ${LDAP_TYPE}  ReadOnly         ${GROUP_NAME}  ${HTTP_FORBIDDEN}

    # Verify LDAP user with Operator privilege able to do host poweron.
    ${LDAP_TYPE}  Operator         ${GROUP_NAME}  ${HTTP_OK}

    # Verify LDAP user with Administrator privilege able to do host poweron.
    ${LDAP_TYPE}  Administrator    ${GROUP_NAME}  [${HTTP_OK},${HTTP_NO_CONTENT}]


Configure IP Address Via Different User Roles And Verify
    [Documentation]  Configure IP address via different user roles and verify.
    [Tags]  Configure_IP_Address_Via_Different_User_Roles_And_Verify
    [Teardown]  Restore LDAP Privilege

    [Template]  Update LDAP User Role And Configure IP Address
    # Verify LDAP user with Administrator privilege is able to configure IP address.
    ${LDAP_TYPE}  Administrator    ${GROUP_NAME}  ${HTTP_OK}

    # Verify LDAP user with ReadOnly privilege is forbidden to configure IP address.
    ${LDAP_TYPE}  ReadOnly         ${GROUP_NAME}  ${HTTP_FORBIDDEN}

    # Verify LDAP user with Operator privilege is forbidden to configure IP address.
    ${LDAP_TYPE}  Operator         ${GROUP_NAME}  ${HTTP_FORBIDDEN}


Delete IP Address Via Different User Roles And Verify
    [Documentation]  Delete IP address via different user roles and verify.
    [Tags]  Delete_IP_Address_Via_Different_User_Roles_And_Verify
    [Teardown]  Run Keywords  Restore LDAP Privilege  AND  FFDC On Test Case Fail

    [Template]  Update LDAP User Role And Delete IP Address
    # Verify LDAP user with Administrator privilege is able to delete IP address.
    ${LDAP_TYPE}  Administrator    ${GROUP_NAME}  [${HTTP_OK},${HTTP_NO_CONTENT}]

    # Verify LDAP user with ReadOnly privilege is forbidden to delete IP address.
    ${LDAP_TYPE}  ReadOnly         ${GROUP_NAME}  [${HTTP_FORBIDDEN}]

    # Verify LDAP user with Operator privilege is forbidden to delete IP address.
    ${LDAP_TYPE}  Operator         ${GROUP_NAME}  [${HTTP_FORBIDDEN}]


Read Network Configuration Via Different User Roles And Verify
    [Documentation]  Read network configuration via different user roles and verify.
    [Tags]  Read_Network_Configuration_Via_Different_User_Roles_And_Verify
    [Teardown]  Restore LDAP Privilege

    [Template]  Update LDAP User Role And Read Network Configuration
    ${LDAP_TYPE}  Administrator  ${GROUP_NAME}  ${HTTP_OK}

    ${LDAP_TYPE}  ReadOnly       ${GROUP_NAME}  ${HTTP_OK}

    ${LDAP_TYPE}  Operator       ${GROUP_NAME}  ${HTTP_OK}

Switch LDAP Type And Verify Login Fails
    [Documentation]  Switch LDAP type and verify login fails.
    [Tags]  Switch_LDAP_Type_And_Verify_Login_Fails

    # Check Login with LDAP Type is working
    Create LDAP Configuration
    Redfish Verify LDAP Login

    # Disable the LDAP Type from OpenLDAP to ActiveDirectory or vice-versa
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body={'${LDAP_TYPE}': {'ServiceEnabled': ${False}}}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]

    # Enable the inverse LDAP type
    Disable Other LDAP  ${True}
    Create LDAP Configuration
    ...  ${LDAP_TYPE_1}  ${LDAP_SERVER_URI_1}  ${LDAP_BIND_DN_1}  ${LDAP_BIND_DN_PASSWORD_1}  ${LDAP_BASE_DN_1}
    Redfish.Logout
    Sleep  ${ldap_timeout}

    # Check if Login works via Inverse LDAP
    Redfish.Login  ${LDAP_USER_1}  ${LDAP_USER_PASSWORD_1}
    Redfish.Logout
    Sleep  ${ldap_timeout}

    # Login using LDAP type must fail
    Redfish Verify LDAP Login  ${False}
    Redfish.Logout

Verify Local User Management And Operations Continue During LDAP Unreachability
    [Documentation]  Verify that local admin can create and manage local users even when LDAP server is unreachable.
    ...  This ensures BMC remains manageable when LDAP authentication is unavailable.
    [Tags]  Verify_Local_User_Management_And_Operations_Continue_During_LDAP_Unreachability
    [Setup]  Run Keywords  Create LDAP Configuration  ${LDAP_TYPE}  ${ldap_unreachable_uri}
    ...  ${LDAP_BIND_DN}  ${LDAP_BIND_DN_PASSWORD}  ${LDAP_BASE_DN}  AND  Sleep  15s
    ...  AND  Verify LDAP Is Unreachable
    [Teardown]  Run Keywords  Restore LDAP URL  AND  Delete Local User If Exists  ${test_local_user}
    ...  AND  FFDC On Test Case Fail

    # Login back with local admin user.
    Redfish.Login

    # Try to create a test user with admin privilege using local admin.
    Redfish Create User  ${test_local_user}  ${test_user_password}  Administrator  ${True}

    # Verify the user was created with Administrator privilege.
    Verify User Role  ${test_local_user}  Administrator

    # Verify login with the newly created admin user.
    Redfish.Logout
    Redfish.Login  ${test_local_user}  ${test_user_password}
    Redfish.Logout

    # Login back with local admin to change privilege.
    Redfish.Login

    # Change the privilege from Administrator to ReadOnly.
    Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  body={'RoleId': 'ReadOnly'}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]

    # Verify the privilege was changed to ReadOnly
    Verify User Role  ${test_local_user}  ReadOnly

    # Verify login with ReadOnly user and check read operations work.
    Redfish.Logout
    Redfish.Login  ${test_local_user}  ${test_user_password}

    # Verify ReadOnly user can read firmware inventory.
    ${resp}=  Redfish.Get  /redfish/v1/UpdateService/FirmwareInventory
    Should Be True  ${resp.dict["Members@odata.count"]} >= ${1}

    # Verify ReadOnly user cannot perform write operations.
    Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  body={'RoleId': 'ReadOnly'}
    ...  valid_status_codes=[${HTTP_FORBIDDEN}]

    # Cleanup - logout and login with admin.
    Redfish.Logout
    Redfish.Login


Verify Local Admin User Creation When LDAP Is Unreachable
    [Documentation]  Verify local administrator user can be created and used when LDAP is unreachable.
    [Tags]  Verify_Local_Admin_User_Creation_When_LDAP_Is_Unreachable
    [Teardown]  Run Keywords  Redfish.Login  AND
    ...  Run Keyword And Ignore Error  Redfish.Delete  /redfish/v1/AccountService/Accounts/${ldap_local_admin_user}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]  AND
    ...  Run Keyword And Ignore Error  Restore LDAP URL  AND  FFDC On Test Case Fail

    # Configure LDAP to use an unreachable server.
    Create LDAP Configuration  ${LDAP_TYPE}  ${ldap_unreachable_uri}
    ...  ${LDAP_BIND_DN}  ${LDAP_BIND_DN_PASSWORD}  ${LDAP_BASE_DN}

    # Explicitly verify LDAP server is unreachable.
    Verify LDAP Is Unreachable

    # Create a local administrator user.
    Redfish Create User  ${ldap_local_admin_user}  ${local_admin_password}  Administrator  ${True}  ${True}
    Redfish.Logout

    # Verify the newly created local administrator user is able to log in.
    Redfish.Login  ${ldap_local_admin_user}  ${local_admin_password}
    Redfish.Logout

Create LDAP Config With Various Port Numbers
    [Documentation]  Verify LDAP configuration creation with various valid and invalid port numbers.
    [Tags]  Create_LDAP_Config_With_Various_Port_Numbers
    [Setup]  Redfish.Login
    [Template]  Create LDAP Config With Port And Verify
    [Teardown]  Redfish.Logout

    # port_value              expected_status
    99999                     ${HTTP_BAD_REQUEST}
    invalid_port              ${HTTP_BAD_REQUEST}
    @#$%                      ${HTTP_BAD_REQUEST}
    -1                        ${HTTP_BAD_REQUEST}
    ${EMPTY}                  ${HTTP_OK}, ${HTTP_NO_CONTENT}

Verify LDAP User Creates Local User And Local User Changes Privilege
    [Documentation]  Verify LDAP admin user creates local users with different privileges,
    ...  then test privilege modification by local admin user (should succeed) and
    ...  local readonly user (should be forbidden due to insufficient permissions).
    ...  Note: Teardown uses FFDC only — Redfish session is restored inside the FINALLY
    ...  block of the template keyword to guarantee cleanup on every iteration.
    [Tags]  Verify_LDAP_User_Creates_Local_User_And_Local_User_Changes_Privilege
    [Setup]  Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  Administrator  ${GROUP_NAME}
    [Template]  LDAP User Creates Local User And Privilege Change By Local User
    [Teardown]  FFDC On Test Case Fail

    # initial_privilege    changer_type    new_privilege          expected_result
    ${privilege_admin}     Local_Admin     ${privilege_readonly}  Success
    ${privilege_readonly}  Local_Admin     ${privilege_admin}     Success
    ${privilege_admin}     Local_ReadOnly  ${privilege_readonly}  Forbidden
    ${privilege_readonly}  Local_ReadOnly  ${privilege_admin}     Forbidden

Verify Local Administrator Creates Users And LDAP User Changes Privilege
    [Documentation]  Verify local administrator user creates users with different privileges
    ...  (Administrator and ReadOnly), then LDAP admin user changes the privilege
    ...  (ReadOnly to Administrator and Administrator to ReadOnly).
    [Tags]  Verify_Local_Administrator_Creates_Users_And_LDAP_User_Changes_Privilege
    [Setup]  Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  Administrator  ${GROUP_NAME}
    [Template]  Creator User Creates Local User And LDAP User Changes Privilege
    [Teardown]  Run Keywords  Cleanup Local User And Restore Session  ${test_local_user}
    ...  AND  FFDC On Test Case Fail

    # Creator must be a local user with Administrator role.
    # creator_user          creator_password     initial_privilege  new_privilege
    ${OPENBMC_USERNAME}     ${OPENBMC_PASSWORD}  ReadOnly           Administrator
    ${OPENBMC_USERNAME}     ${OPENBMC_PASSWORD}  Administrator      ReadOnly

Verify Privilege Change By Local Admin When LDAP Is Unreachable
    [Documentation]  Verify that a local admin can change a user's privilege even when LDAP is
    ...  unreachable. Creates a test user with Administrator privilege, configures LDAP with an
    ...  unreachable server, confirms LDAP login is blocked, then changes the privilege to ReadOnly
    ...  via local admin and verifies the result.
    [Tags]  Verify_Privilege_Change_By_Local_Admin_When_LDAP_Is_Unreachable
    [Teardown]  Run Keywords  Redfish.Login  AND  Create LDAP Configuration  AND
    ...  Run Keyword And Ignore Error  Delete Local User If Exists  ${test_local_user}  AND
    ...  FFDC On Test Case Fail

    # Create test user with Administrator privilege.
    Redfish Create User  ${test_local_user}  ${test_user_password}  ${privilege_admin}  ${True}  ${True}

    # Verify the user was created with Administrator privilege.
    Verify User Role  ${test_local_user}  ${privilege_admin}

    # Verify newly created admin user can login.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}

    # Establish admin session: Verify User Login And Logout ends with no active session.
    Redfish.Login

    # Reconfigure LDAP to use an unreachable server to simulate LDAP unreachability.
    Create LDAP Configuration  ${LDAP_TYPE}  ${ldap_unreachable_uri}
    ...  ${LDAP_BIND_DN}  ${LDAP_BIND_DN_PASSWORD}  ${LDAP_BASE_DN}

    # Confirm LDAP is unreachable — local admin session remains active for the privilege change.
    Verify LDAP Is Unreachable

    # Change privilege from Administrator to ReadOnly using local admin.
    Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  body={'RoleId': '${privilege_readonly}'}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

    # Verify the privilege was successfully changed to ReadOnly.
    Verify User Role  ${test_local_user}  ${privilege_readonly}

    # Verify test user can login with ReadOnly privilege.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}

Verify Local User Created By LDAP Admin Disabled By Local Admin And Enabled By Service User
    [Documentation]  Create local user from LDAP admin user, disable the user using local admin
    ...  user and then enable via service user and verify.
    [Tags]  Verify_Local_User_Created_By_LDAP_Admin_Disabled_By_Local_Admin_And_Enabled_By_Service_User
    [Setup]  Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  ${privilege_admin}  ${GROUP_NAME}
    [Teardown]  Run Keywords  Redfish.Login  AND
    ...  Run Keyword And Ignore Error  Cleanup Local User And Restore Session  ${test_local_user}  AND
    ...  Run Keyword And Ignore Error  Restore LDAP Privilege  AND  FFDC On Test Case Fail

    # Login with LDAP admin user and create test user with ReadOnly privilege.
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Create Local User And Verify Login  ${test_local_user}  ${test_user_password}  ${privilege_readonly}  force=${True}

    # Login with local admin and disable the test user account.
    Redfish.Login  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}
    Set User Account Enabled State  ${test_local_user}  ${False}

    # Verify user account is in disabled state.
    Verify User Account Enabled State  ${test_local_user}  ${False}
    ...  msg=User account was not disabled by local admin.

    # Verify disabled user cannot login.
    Verify User Cannot Login  ${test_local_user}  ${test_user_password}

    # Login with service user and enable the test user account.
    Redfish.Login  ${service_user}  ${OPENBMC_PASSWORD}
    Set User Account Enabled State  ${test_local_user}  ${True}

    # Verify user account is in enabled state.
    Verify User Account Enabled State  ${test_local_user}  ${True}
    ...  msg=User account was not enabled by service user.

    # Verify re-enabled user can login successfully.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}


Verify Local User Disable And Enable By LDAP Admin
    [Documentation]  Create local user using default admin session, disable the user using
    ...  LDAP admin user and then enable via the same LDAP admin user and verify.
    [Tags]  Verify_Local_User_Disable_And_Enable_By_LDAP_Admin
    [Setup]  Run Keywords  Redfish.Login  AND
    ...  Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  Administrator  ${GROUP_NAME}
    [Teardown]  Run Keywords  Redfish.Logout  AND
    ...  Cleanup Local User And Restore Session  ${test_local_user}  AND
    ...  Run Keyword And Ignore Error  Restore LDAP Privilege  AND
    ...  FFDC On Test Case Fail

    # Login with default admin session and create test user with ReadOnly privilege.
    Create Local User And Verify Login  ${test_local_user}  ${test_user_password}  ReadOnly

    # Login with LDAP admin and disable the test user account.
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Set User Account Enabled State  ${test_local_user}  ${False}
    Verify User Account Enabled State  ${test_local_user}  ${False}
    ...  msg=User account was not disabled by LDAP admin.
    Redfish.Logout

    # Verify disabled user cannot login.
    Verify User Cannot Login  ${test_local_user}  ${test_user_password}

    # Login with LDAP admin and re-enable the test user account.
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Set User Account Enabled State  ${test_local_user}  ${True}
    Verify User Account Enabled State  ${test_local_user}  ${True}
    ...  msg=User account was not enabled by LDAP admin.

    # Verify re-enabled user can login successfully.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}


Verify Privilege Change When LDAP Is Unreachable
    [Documentation]  Verify that a local admin can still change the privilege of a user
    ...  originally created by an LDAP admin, even when LDAP is unreachable.
    [Tags]  Verify_Privilege_Change_When_LDAP_Is_Unreachable
    [Teardown]  Run Keywords  Redfish.Login  AND  Create LDAP Configuration  AND  FFDC On Test Case Fail

    Change User Privilege When LDAP Unreachable


Verify Password Change On Local User By Creator And Changer Roles
    [Documentation]  Verify that a local user password can or cannot be changed
    ...  depending on the creator of the user and the role of the user attempting
    ...  the password change.
    [Tags]  Verify_Password_Change_On_Local_User_By_Creator_And_Changer_Roles
    [Template]  Verify Password Change On Local User By Creator And Changer Role
    [Teardown]  FFDC On Test Case Fail

    # creator_type    initial_privilege       changer_type      expected_result
    Local_Admin       ${privilege_readonly}   LDAP_User         Success
    Local_Admin       ${privilege_admin}      LDAP_User         Success
    Local_Admin       ${privilege_admin}      LDAP_ReadOnly     Fail
    Local_Admin       ${privilege_readonly}   LDAP_ReadOnly     Fail
    LDAP_Admin        ${privilege_readonly}   Local_Admin       Success


Verify Delete Admin User Via Local Admin When LDAP Is Unreachable
    [Documentation]  Verify that a local admin can delete an admin user account
    ...  when the LDAP server is unreachable.
    [Tags]  Verify_Delete_Admin_User_Via_Local_Admin_When_LDAP_Is_Unreachable
    [Setup]  Run Keywords
    ...  Redfish.Login  AND
    ...  Delete Local User If Exists  ${test_local_user}
    [Teardown]  Run Keywords
    ...  Redfish.Login  AND
    ...  Run Keyword And Ignore Error  Restore LDAP URL  AND
    ...  Run Keyword And Ignore Error  Delete Local User If Exists  ${test_local_user}  AND
    ...  FFDC On Test Case Fail

    # Create new local admin user and verify login works.
    Redfish Create User  ${test_local_user}  ${test_user_password}  ${privilege_admin}  ${True}  ${True}
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}

    # Ensure local admin session is active and user is present in account list.
    Redfish.Login
    ${accounts_list}=  Redfish_Utils.Get Member List  ${REDFISH_ACCOUNTS_URI}
    List Should Contain Value  ${accounts_list}  ${REDFISH_ACCOUNTS_URI}${test_local_user}

    # Reconfigure LDAP to an unreachable server.
    Create LDAP Configuration  ${LDAP_TYPE}  ${ldap_unreachable_uri}
    ...  ${LDAP_BIND_DN}  ${LDAP_BIND_DN_PASSWORD}  ${LDAP_BASE_DN}

    # Confirm LDAP is unreachable (verifies LDAP login fails and restores local admin session).
    Verify LDAP Is Unreachable

    # Delete the admin user via local admin.
    Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

    # Verify user account no longer exists in account list and GET returns 404.
    ${final_accounts_list}=  Redfish_Utils.Get Member List  ${REDFISH_ACCOUNTS_URI}
    List Should Not Contain Value  ${final_accounts_list}  ${REDFISH_ACCOUNTS_URI}${test_local_user}

    Redfish.Get  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  valid_status_codes=[${HTTP_NOT_FOUND}]

    Verify User Cannot Login  ${test_local_user}  ${test_user_password}


Verify Privilege Change Fails For LDAP User When LDAP Is Unreachable
    [Documentation]  Verify that when the LDAP server is unreachable, LDAP users cannot
    ...  authenticate to change a user's privilege, ensuring the user's role remains
    ...  unchanged, while a local admin user can still successfully change the privilege
    ...  from Administrator to ReadOnly.
    [Tags]  Verify_Privilege_Change_Fails_For_LDAP_User_When_LDAP_Is_Unreachable
    [Setup]  Run Keywords
    ...  Redfish.Login  AND
    ...  Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  ${privilege_admin}  ${GROUP_NAME}  AND
    ...  Delete Local User If Exists  ${test_local_user}
    [Teardown]  Run Keywords
    ...  Redfish.Login  AND
    ...  Run Keyword And Ignore Error  Create LDAP Configuration  AND
    ...  Run Keyword And Ignore Error  Restore LDAP Privilege  AND
    ...  Run Keyword And Ignore Error  Delete Local User If Exists  ${test_local_user}  AND
    ...  FFDC On Test Case Fail

    # Create test user with Administrator privilege using local admin.
    Redfish Create User  ${test_local_user}  ${test_user_password}  ${privilege_admin}  ${True}  ${True}

    # Verify the test user was created with Administrator privilege.
    Verify User Role  ${test_local_user}  ${privilege_admin}

    # Verify newly created test user can login and logout.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}

    # Control: while LDAP is reachable the same LDAP user must be authorised to patch accounts.
    ${status}=  Get HTTP Status Of LDAP User Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  {"RoleId": "${privilege_admin}"}
    Should Be True  '${status}' in ('${HTTP_OK}', '${HTTP_NO_CONTENT}')
    ...  msg=Control request by LDAP user failed (HTTP ${status}) while LDAP was reachable.

    # Re-establish local admin session.
    Redfish.Login

    # Reconfigure LDAP to use an unreachable server.
    Create LDAP Configuration  ${LDAP_TYPE}  ${ldap_unreachable_uri}
    ...  ${LDAP_BIND_DN}  ${LDAP_BIND_DN_PASSWORD}  ${LDAP_BASE_DN}

    # Confirm LDAP is unreachable (LDAP login must fail; local admin session is restored).
    Verify LDAP Is Unreachable

    # Attempt to change test user privilege from Administrator to ReadOnly using LDAP user credentials.
    # Expect 401 Unauthorized or 403 Forbidden since LDAP server is unreachable.
    ${status}=  Get HTTP Status Of LDAP User Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  {"RoleId": "${privilege_readonly}"}
    Should Contain Any  ${status}  ${HTTP_UNAUTHORIZED}  ${HTTP_FORBIDDEN}
    ...  msg=Expected HTTP ${HTTP_UNAUTHORIZED} or ${HTTP_FORBIDDEN} for an LDAP user while LDAP is unreachable, got ${status}.

    # Confirm the target user's role was not altered and remains Administrator.
    Verify User Role  ${test_local_user}  ${privilege_admin}

    # Change privilege from Administrator to ReadOnly using local admin.
    Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  body={'RoleId': '${privilege_readonly}'}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

    # Verify the privilege was successfully changed to ReadOnly.
    Verify User Role  ${test_local_user}  ${privilege_readonly}

    # Verify test user can login with ReadOnly privilege.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}


*** Keywords ***

Redfish Verify LDAP Login
    [Documentation]  LDAP user log into BMC.
    [Arguments]  ${valid_status}=${True}

    # Description of argument(s):
    # valid_status  Expected status of LDAP login ("True" or "False").

    # According to our repo coding rules, Redfish.Login is to be done in Suite
    # Setup and Redfish.Logout is to be done in Suite Teardown.  For any
    # deviation from this rule (such as in this keyword), the deviant code
    # must take steps to restore us to our original logged-in state.

    ${status}=  Run Keyword And Return Status  Redfish.Login  ${LDAP_USER}
    ...  ${LDAP_USER_PASSWORD}
    Valid Value  status  [${valid_status}]
    Redfish.Logout
    Redfish.Login

Verify LDAP Is Unreachable
    [Documentation]  Verify that LDAP server is unreachable by attempting LDAP login.

    # Try to login with LDAP user - should fail due to unreachable LDAP server.
    ${ldap_login_status}=  Run Keyword And Return Status
    ...  Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Should Be Equal  ${ldap_login_status}  ${False}
    ...  msg=LDAP is accessible, please test when it is in unreachable state.

    Redfish.Login

Update LDAP Config And Verify Set Host Name
    [Documentation]  Update LDAP config and verify by attempting to set host name.
    [Arguments]  ${group_name}  ${group_privilege}=Administrator
    ...  ${valid_status_codes}=[${HTTP_OK}]
    [Teardown]  Run Keywords  Redfish.Logout  AND  Redfish.Login

    # Description of argument(s):
    # group_name                    The group name of user.
    # group_privilege               The group privilege ("Administrator",
    #                               "Operator", "User" or "Callback").
    # valid_status_codes            Expected return code(s) from patch
    #                               operation (e.g. "200") used to update
    #                               HostName.  See prolog of rest_request
    #                               method in redfish_plus.py for details.
    Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  ${group_privilege}  ${group_name}

    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    # Verify that the LDAP user in ${group_name} with the given privilege is
    # allowed to change the hostname.
    Redfish.Patch  ${REDFISH_NW_ETH0_URI}  body={'HostName': '${hostname}'}
    ...  valid_status_codes=${valid_status_codes}

Set User Account Enabled State
    [Documentation]  Set user account enabled or disabled state.
    [Arguments]  ${username}  ${enabled_state}

    # Description of argument(s):
    # username        The username of the user account.
    # enabled_state   ${True} to enable, ${False} to disable.

    ${payload}=  Create Dictionary  Enabled=${enabled_state}
    Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${username}  body=&{payload}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

Verify User Role
    [Documentation]  Verify user account role.
    [Arguments]  ${username}  ${expected_role}

    # Description of argument(s):
    # username       The username of the user account.
    # expected_role  The expected role (e.g., Administrator, ReadOnly).

    ${resp}=  Redfish.Get  ${REDFISH_ACCOUNTS_URI}${username}
    Should Be Equal As Strings  ${resp.dict['RoleId']}  ${expected_role}
    ...  msg=User role mismatch. Expected: ${expected_role}, Got: ${resp.dict['RoleId']}


Verify User Account Enabled State
    [Documentation]  Verify user account enabled state.
    [Arguments]  ${username}  ${expected_state}  ${msg}=User account state mismatch

    # Description of argument(s):
    # username         The username of the user account.
    # expected_state   Expected enabled state (${True} or ${False}).
    # msg              Custom error message.

    ${user_enabled}=  Redfish.Get Attribute
    ...  ${REDFISH_ACCOUNTS_URI}${username}  Enabled
    Should Be Equal  ${user_enabled}  ${expected_state}  msg=${msg}


Verify User Cannot Login
    [Documentation]  Verify that user cannot login (negative test).
    [Arguments]  ${username}  ${password}

    # Description of argument(s):
    # username  The username of the user account.
    # password  The password of the user account.

    ${status}=  Run Keyword And Return Status
    ...  Redfish.Login  ${username}  ${password}
    Should Be Equal  ${status}  ${False}
    ...  msg=User ${username} was able to login when it should be disabled.


Verify User Login And Logout
    [Documentation]  Verify user can login and logout successfully.
    [Arguments]  ${username}  ${password}

    # Description of argument(s):
    # username  The username of the user account.
    # password  The password of the user account.

    Redfish.Logout
    Redfish.Login  ${username}  ${password}
    Redfish.Logout


Cleanup Local User And Restore Session
    [Documentation]  Cleanup test user account and restore admin session.
    [Arguments]  ${username}

    # Description of argument(s):
    # username  The username of the local user account to delete.

    Run Keyword And Ignore Error  Redfish.Logout
    Redfish.Login
    Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${username}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]


Disable Other LDAP
    [Documentation]  Disable other LDAP configuration.
    [Arguments]  ${service_state}=${False}

    # Description of argument(s):
    # service_state    Service state (True or False).

    # First disable other LDAP.
    ${inverse_ldap_type}=  Set Variable If  '${LDAP_TYPE}' == 'LDAP'  ActiveDirectory  LDAP
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body={'${inverse_ldap_type}': {'ServiceEnabled': ${service_state}}}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}


Config LDAP URL
    [Documentation]  Config LDAP URL.
    [Arguments]  ${ldap_server_uri}=${LDAP_SERVER_URI}  ${expected_status}=${TRUE}

    # Description of argument(s):
    # ldap_server_uri    LDAP server uri (e.g. "ldap://XX.XX.XX.XX/").
    # expected_status    Expected state (True or False).

    VAR  @{ldap_server_uris}  ${ldap_server_uri}
    Config LDAP URLs  ${ldap_server_uris}  ${expected_status}


Config LDAP URLs
    [Documentation]  Configure LDAP URLs from a list of server URIs.
    [Arguments]  ${ldap_server_uris}  ${expected_status}=${TRUE}

    # Description of argument(s):
    # ldap_server_uris   List of LDAP server URIs (e.g. ["ldap://192.0.2.1/", "ldap://192.0.2.2/"]).
    # expected_status    Expected state (True or False).

    VAR  &{ldap_config}  ServiceAddresses=${ldap_server_uris}
    ${body}=  Create Dictionary  ${ldap_type}=${ldap_config}
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body=${body}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}
    # After update, LDAP login.
    ${status}=  Run Keyword And Return Status  Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Valid Value  status  [${expected_status}]

    Redfish.Logout
    Redfish.Login


Restore LDAP URL
    [Documentation]  Restore LDAP URL.

    # Restoring the working LDAP server uri.
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body={'${ldap_type}': {'ServiceAddresses': ['${LDAP_SERVER_URI}']}}
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Sleep  ${ldap_timeout}


Restore AccountLockout Attributes
    [Documentation]  Restore AccountLockout Attributes.

    IF  &{old_account_service} == &{EMPTY}  RETURN
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body=[('AccountLockoutDuration', ${old_account_service['AccountLockoutDuration']})]
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService
    ...  body=[('AccountLockoutThreshold', ${old_account_service['AccountLockoutThreshold']})]
    ...  valid_status_codes=[${HTTP_OK},${HTTP_NO_CONTENT}]

Suite Setup Execution
    [Documentation]  Do suite setup tasks.

    Valid Value  LDAP_TYPE  valid_values=["ActiveDirectory", "LDAP"]
    Valid Value  LDAP_USER
    Valid Value  LDAP_USER_PASSWORD
    Valid Value  GROUP_PRIVILEGE
    Valid Value  GROUP_NAME
    Valid Value  LDAP_SERVER_URI
    Valid Value  LDAP_BIND_DN_PASSWORD
    Valid Value  LDAP_BIND_DN
    Valid Value  LDAP_BASE_DN

    Redfish.Login
    # For secure LDAP (ldaps://), upload certificates so the BMC can verify
    # the LDAP server's TLS certificate on login.
    ${is_secure}=  Run Keyword And Return Status
    ...  Should Start With  ${LDAP_SERVER_URI}  ldaps://
    IF  ${is_secure}
        Upload LDAP Certificates If Provided
    END
    # Call 'Get LDAP Configuration' to verify that LDAP configuration exists.
    Get LDAP Configuration  ${LDAP_TYPE}
    Set Suite Variable  ${old_ldap_privilege}
    Disable Other LDAP
    Create LDAP Configuration
    Update LDAP Configuration With LDAP User Role And Group
    ...  ${LDAP_TYPE}  ${GROUP_PRIVILEGE}  ${GROUP_NAME}
    ${hostname}=  Redfish.Get Attribute  ${REDFISH_NW_PROTOCOL_URI}  HostName
    # Verify LDAP user can login after certificates and LDAP config are in place.
    ${login_status}=  Run Keyword And Return Status
    ...  Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    IF  not ${login_status}
        Fatal Error  Cannot proceed: LDAP user login failed.
    END

LDAP Suite Teardown Execution
    [Documentation]  Restore ldap configuration, delete unused redfish session.

    Restore LDAP Privilege
    Redfish.Logout
    Run Keyword And Ignore Error  Delete All Redfish Sessions


Set Read Privilege And Check Firmware Inventory
    [Documentation]  Set read privilege and check firmware inventory.
    [Arguments]  ${read_privilege}

    # Description of argument(s):
    # read_privilege  The read privilege role (e.g. "User" / "Callback").

    Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  ${read_privilege}  ${GROUP_NAME}

    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    # Verify that the LDAP user with read privilege is able to read inventory.
    ${resp}=  Redfish.Get  /redfish/v1/UpdateService/FirmwareInventory
    Should Be True  ${resp.dict["Members@odata.count"]} >= ${1}
    Length Should Be  ${resp.dict["Members"]}  ${resp.dict["Members@odata.count"]}
    Redfish.Logout
    Redfish.Login


Set Read Privilege And Check Poweron
    [Documentation]  Set read privilege and power on should not be possible.
    [Arguments]  ${read_privilege}

    # Description of argument(s):
    # read_privilege  The read privilege role (e.g. "User" / "Callback").

    Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  ${read_privilege}  ${GROUP_NAME}
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Redfish.Post  ${REDFISH_POWER_URI}
    ...  body={'ResetType': 'On'}   valid_status_codes=[401, 403]
    Redfish.Logout
    Redfish.Login


Get LDAP Configuration
    [Documentation]  Retrieve LDAP Configuration.
    [Arguments]   ${ldap_type}

    # Description of argument(s):
    # ldap_type  The LDAP type ("ActiveDirectory" or "LDAP").

    ${ldap_config}=  Redfish.Get Properties  ${REDFISH_BASE_URI}AccountService
    RETURN  ${ldap_config["${ldap_type}"]}


Get LDAP Privilege
    [Documentation]  Get LDAP privilege and return it.

    ${ldap_config}=  Get LDAP Configuration  ${LDAP_TYPE}
    ${num_list_entries}=  Get Length  ${ldap_config["RemoteRoleMapping"]}
    IF  ${num_list_entries} == ${0}  RETURN  @{EMPTY}

    RETURN  ${ldap_config["RemoteRoleMapping"][0]["LocalRole"]}


Restore LDAP Privilege
    [Documentation]  Restore the LDAP privilege to its original value.

    Redfish.Login
    IF  '${old_ldap_privilege}' == '${EMPTY}' or '${old_ldap_privilege}' == '[]'  RETURN
    # Log back in to restore the original privilege.
    Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  ${old_ldap_privilege}  ${GROUP_NAME}

    Sleep  18s

Verify Host Power Status
    [Documentation]  Verify the Host power status and do host power on/off respectively.
    [Arguments]  ${expected_power_status}

    # Description of argument(s):
    # expected_power_status  State of Host e.g. Off or On.

    ${power_status}=  Redfish.Get Attribute  /redfish/v1/Chassis/${CHASSIS_ID}  PowerState
    IF  '${power_status}' == '${expected_power_status}'  RETURN

    IF  '${power_status}' == 'Off'
        Redfish Power On
    ELSE
        Redfish Power Off
    END

Update LDAP User Role And Host Poweroff
    [Documentation]  Update LDAP user role and do host poweroff.
    [Arguments]  ${ldap_type}  ${group_privilege}  ${group_name}  ${valid_status_code}=[${HTTP_OK,${HTTP_NO_CONTENT}]
    [Teardown]  Run Keywords  Redfish.Logout  AND  Redfish.Login

    # Description of argument(s):
    # ldap_type          The LDAP type ("ActiveDirectory" or "LDAP").
    # group_privilege    The group privilege ("Administrator", "Operator" or "ReadOnly").
    # group_name         The group name of user.
    # valid_status_code  The expected valid status code.

    # check Host state and do the power on/off if needed.
    Verify Host Power Status  On

    Update LDAP Configuration With LDAP User Role And Group  ${ldap_type}
    ...  ${group_privilege}  ${group_name}

    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}

    Redfish.Post  ${REDFISH_POWER_URI}
    ...  body={'ResetType': 'ForceOff'}   valid_status_codes=${valid_status_code}

    IF  ${valid_status_code} == ${HTTP_FORBIDDEN}  RETURN
    Wait Until Keyword Succeeds  1 min  10 sec  Verify Host Power State  Off

Update LDAP User Role And Host Poweron
    [Documentation]  Update LDAP user role and do host poweron.
    [Arguments]  ${ldap_type}  ${group_privilege}  ${group_name}
    ...  ${valid_status_code}=[${HTTP_OK,${HTTP_NO_CONTENT}]
    [Teardown]  Run Keywords  Redfish.Logout  AND  Redfish.Login

    # Description of argument(s):
    # ldap_type          The LDAP type ("ActiveDirectory" or "LDAP").
    # group_privilege    The group privilege ("Administrator", "Operator" or "ReadOnly").
    # group_name         The group name of user.
    # valid_status_code  The expected valid status code.

    # check Host state and do the power on/off if needed.
    Verify Host Power Status  Off

    Update LDAP Configuration With LDAP User Role And Group  ${ldap_type}
    ...  ${group_privilege}  ${group_name}

    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}

    Redfish.Post  ${REDFISH_POWER_URI}
    ...  body={'ResetType': 'On'}   valid_status_codes=${valid_status_code}

    IF  ${valid_status_code} == ${HTTP_FORBIDDEN}  RETURN
    Verify Host Is Up


Update LDAP User Role And Configure IP Address
    [Documentation]  Update LDAP user role and configure IP address.
    [Arguments]  ${ldap_type}  ${group_privilege}  ${group_name}  ${valid_status_code}=${HTTP_OK}
    [Teardown]  Run Keywords  Redfish.Logout  AND  Redfish.Login  AND  Delete IP Address  ${test_ip}

    # Description of argument(s):
    # ldap_type          The LDAP type ("ActiveDirectory" or "LDAP").
    # group_privilege    The group privilege ("Administrator", "Operator" or "ReadOnly").
    # group_name         The group name of user.
    # valid_status_code  The expected valid status code.

    Update LDAP Configuration With LDAP User Role And Group  ${ldap_type}
    ...  ${group_privilege}  ${group_name}

    Redfish.Logout

    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}

    ${test_gateway}=  Get BMC Default Gateway

    Add IP Address  ${test_ip}  ${test_mask}  ${test_gateway}  ${valid_status_code}


Update LDAP User Role And Delete IP Address
    [Documentation]  Update LDAP user role and delete IP address.
    [Arguments]  ${ldap_type}  ${group_privilege}  ${group_name}  ${valid_status_code}=[${HTTP_OK},${HTTP_ACCEPTED},${HTTP_NO_CONTENT}]
    [Teardown]  Run Keywords  Redfish.Logout  AND  Redfish.Login  AND  Delete IP Address  ${test_ip}

    # Description of argument(s):
    # ldap_type          The LDAP type ("ActiveDirectory" or "LDAP").
    # group_privilege    The group privilege ("Administrator", "Operator" or "ReadOnly").
    # group_name         The group name of user.
    # valid_status_code  The expected valid status code.

    ${test_gateway}=  Get BMC Default Gateway

    # Configure IP address before deleting via LDAP user roles.
    Add IP Address  ${test_ip}  ${test_mask}  ${test_gateway}

    Update LDAP Configuration With LDAP User Role And Group  ${ldap_type}
    ...  ${group_privilege}  ${group_name}

    Redfish.Logout

    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}

    Delete IP Address  ${test_ip}  ${valid_status_code}


Update LDAP User Role And Read Network Configuration
    [Documentation]  Update LDAP user role and read network configuration.
    [Arguments]  ${ldap_type}  ${group_privilege}  ${group_name}  ${valid_status_code}=${HTTP_OK}
    [Teardown]  Run Keywords  Redfish.Logout  AND  Redfish.Login

    # Description of argument(s):
    # ldap_type          The LDAP type ("ActiveDirectory" or "LDAP").
    # group_privilege    The group privilege ("Administrator", "Operator" or "ReadOnly").
    # group_name         The group name of user.
    # valid_status_code  The expected valid status code.

    Update LDAP Configuration With LDAP User Role And Group  ${ldap_type}
    ...  ${group_privilege}  ${group_name}

    Redfish.Logout

    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    Redfish.Get  ${REDFISH_NW_ETH0_URI}  valid_status_codes=[${valid_status_code}]


Delete Local User If Exists
    [Documentation]  Delete local user account if it exists.
    [Arguments]  ${user_name}

    # Description of argument(s):
    # user_name  The user name to be deleted if it exists.

    ${user_exists}=  Run Keyword And Return Status
    ...  Redfish.Get  ${REDFISH_ACCOUNTS_URI}${user_name}

    IF  ${user_exists} == ${True}
        Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${user_name}
        ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}, ${HTTP_NOT_FOUND}]
    END


Create LDAP Config With Port And Verify
    [Documentation]  Create LDAP configuration with specified port and verify expected result.
    [Arguments]  ${port_value}  ${expected_status}=${HTTP_BAD_REQUEST}

    # Description of argument(s):
    # port_value       The port value to test (valid/invalid number, string,
    #                  special characters, or empty).
    # expected_status  Expected HTTP status code (default: 400 for invalid
    #                  ports, 200/204 for valid).

    # Build LDAP URI with the specified port.
    VAR    ${base_uri}    '${LDAP_SERVER_URI}'.rstrip('/')    evaluate=True

    # Handle empty/blank port - use URI without port specification.
    ${is_empty}=  Run Keyword And Return Status  Should Be Empty  ${port_value}
    IF    ${is_empty}
        VAR    ${ldap_uri_with_port}    ${base_uri}
    ELSE
        VAR    ${ldap_uri_with_port}    ${base_uri}:${port_value}
    END

    # Build the request body for LDAP configuration.
    ${body}=  Catenate  {'${LDAP_TYPE}':
    ...  {'ServiceEnabled': ${True},
    ...   'ServiceAddresses': ['${ldap_uri_with_port}'],
    ...   'Authentication':
    ...       {'AuthenticationType': 'UsernameAndPassword',
    ...        'Username':'${LDAP_BIND_DN}',
    ...        'Password': '${LDAP_BIND_DN_PASSWORD}'},
    ...   'LDAPService':
    ...       {'SearchSettings':
    ...           {'BaseDistinguishedNames': ['${LDAP_BASE_DN}']}}}}

    # Attempt to patch with the specified port.
    Redfish.Patch  ${REDFISH_BASE_URI}AccountService  body=${body}
    ...  valid_status_codes=[${expected_status}]


LDAP User Creates Local User And Privilege Change By Local User
    [Documentation]  LDAP user creates local user and local user attempts privilege change.
    [Arguments]  ${initial_privilege}  ${changer_type}  ${new_privilege}  ${expected_result}

    # Description of argument(s):
    # initial_privilege  Initial privilege of the created user (Administrator or ReadOnly).
    # changer_type       Type of user changing the privilege (Local_Admin or Local_ReadOnly).
    # new_privilege      New privilege to set (Administrator or ReadOnly).
    # expected_result    Expected result (Success or Forbidden).

    TRY
        # Login with LDAP admin user and ensure clean state before creating users.
        Run Keyword And Ignore Error  Redfish.Logout
        Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}

        # Delete any existing test users from previous runs to ensure isolation.
        Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${test_local_user}
        ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]
        IF  '${changer_type}' == 'Local_Admin'
            Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${local_admin_user}
            ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]
        ELSE
            Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${local_readonly_user}
            ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]
        END

        Redfish Create User  ${test_local_user}  ${test_user_password}  ${initial_privilege}  ${True}
        Verify User Role  ${test_local_user}  ${initial_privilege}
        Verify User Login And Logout  ${test_local_user}  ${test_user_password}

        # Login with BMC admin credentials to create the changer user, then switch to it.
        Redfish.Login  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}

        IF  '${changer_type}' == 'Local_Admin'
            Redfish Create User  ${local_admin_user}  ${local_admin_user_password}  ${privilege_admin}  ${True}
            Run Keyword And Ignore Error  Redfish.Logout
            Redfish.Login  ${local_admin_user}  ${local_admin_user_password}
        ELSE
            Redfish Create User  ${local_readonly_user}  ${local_readonly_user_password}  ${privilege_readonly}  ${True}
            Run Keyword And Ignore Error  Redfish.Logout
            Redfish.Login  ${local_readonly_user}  ${local_readonly_user_password}
        END

        # Attempt privilege change and verify result.
        IF  '${expected_result}' == 'Success'
            Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
            ...  body={'RoleId': '${new_privilege}'}
            ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

            Run Keyword And Ignore Error  Redfish.Logout
            Redfish.Login  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}
            Verify User Role  ${test_local_user}  ${new_privilege}
            Verify User Login And Logout  ${test_local_user}  ${test_user_password}

        ELSE
            Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
            ...  body={'RoleId': '${new_privilege}'}
            ...  valid_status_codes=[${HTTP_FORBIDDEN}]

            Run Keyword And Ignore Error  Redfish.Logout
            Redfish.Login  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}
            Verify User Role  ${test_local_user}  ${initial_privilege}
        END

    FINALLY
        # Cleanup test users after each template iteration.
        Run Keyword And Ignore Error  Redfish.Logout
        Run Keyword And Ignore Error  Redfish.Login  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}
        Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${test_local_user}
        ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]

        IF  '${changer_type}' == 'Local_Admin'
            Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${local_admin_user}
            ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]
        ELSE
            Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${local_readonly_user}
            ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]
        END
    END


Creator User Creates Local User And LDAP User Changes Privilege
    [Documentation]  Creator user creates a local test user, LDAP admin changes the privilege
    ...  and verifies the test user can login with the updated privilege.
    [Arguments]  ${creator_user}  ${creator_password}  ${initial_privilege}  ${new_privilege}
    [Teardown]  Redfish.Login

    # Description of argument(s):
    # creator_user        Username of a local user with Administrator role.
    # creator_password    Password of creator user.
    # initial_privilege   Initial privilege of the created user (Administrator or ReadOnly).
    # new_privilege       New privilege to set by LDAP user (Administrator or ReadOnly).

    # Login with creator user.
    Redfish.Login  ${creator_user}  ${creator_password}

    # Delete any existing test user from previous runs to ensure isolation.
    Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]

    # Create test user with initial privilege.
    Redfish Create User  ${test_local_user}  ${test_user_password}  ${initial_privilege}  ${True}

    # Verify user was created with correct initial privilege.
    Verify User Role  ${test_local_user}  ${initial_privilege}

    # Verify newly created user can login successfully.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}

    # Login with LDAP admin user to change privilege.
    Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}

    # Change privilege from initial to new privilege using LDAP user.
    Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  body={'RoleId': '${new_privilege}'}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

    # Logout from LDAP user.
    Redfish.Logout

    # Login back with default credentials to verify changes.
    Redfish.Login

    # Verify privilege was changed successfully.
    Verify User Role  ${test_local_user}  ${new_privilege}

    # Verify user can login with new privilege.
    Verify User Login And Logout  ${test_local_user}  ${test_user_password}


Create Local User And Verify Login
    [Documentation]  Create a local user with the given privilege and verify login succeeds.
    [Arguments]  ${username}  ${password}  ${role_id}  ${force}=${False}

    # Description of argument(s):
    # username   The local user account name to create.
    # password   The password to assign to the new user.
    # role_id    The role ID for the new user (e.g. "ReadOnly", "Administrator").
    # force      Delete and re-create user if already exists (default: ${False}).

    Redfish Create User  ${username}  ${password}  ${role_id}  ${True}  ${force}
    Verify User Login And Logout  ${username}  ${password}


Change User Privilege When LDAP Unreachable
    [Documentation]  Login as LDAP admin to create a test user with Administrator privilege.
    ...  Reconfigure LDAP to an unreachable server. Verify that the local admin can still
    ...  change the test user's privilege to ReadOnly, confirming local admin operations
    ...  are not blocked by LDAP unavailability.

    TRY
        # Ensure clean state - restore LDAP config, delete test user if exists from a previous run.
        Run Keyword And Ignore Error  Redfish.Logout
        Redfish.Login
        Create LDAP Configuration
        Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${test_local_user}
        ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]

        # Login as LDAP admin to create the test user.
        Redfish.Logout
        Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
        Redfish Create User  ${test_local_user}  ${test_user_password}
        ...  ${privilege_admin}  ${True}  ${True}
        # Switch back to local admin after LDAP admin creates the test user.
        Redfish.Logout
        Redfish.Login  ${OPENBMC_USERNAME}  ${OPENBMC_PASSWORD}

        # Verify user was created with Administrator privilege.
        Verify User Role  ${test_local_user}  ${privilege_admin}
        Verify User Login And Logout  ${test_local_user}  ${test_user_password}

        # Establish local admin session after Verify User Login And Logout ends with no session.
        Redfish.Login

        # Reconfigure LDAP to an unreachable server.
        Create LDAP Configuration  ${LDAP_TYPE}  ${ldap_unreachable_uri}
        ...  ${LDAP_BIND_DN}  ${LDAP_BIND_DN_PASSWORD}  ${LDAP_BASE_DN}

        # Confirm LDAP is unreachable (also verifies LDAP login is rejected).
        Verify LDAP Is Unreachable

        # Local admin changes privilege from Administrator to ReadOnly.
        Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
        ...  body={'RoleId': '${privilege_readonly}'}
        ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NO_CONTENT}]

        # Verify privilege was successfully changed to ReadOnly.
        Verify User Role  ${test_local_user}  ${privilege_readonly}

        # Verify test user can login with ReadOnly privilege.
        Verify User Login And Logout  ${test_local_user}  ${test_user_password}

    FINALLY
        Run Keyword And Ignore Error  Redfish.Logout
        Redfish.Login
        Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${test_local_user}
        ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]
    END


Verify Password Change On Local User By Creator And Changer Role
    [Documentation]  Create a local test user via the specified creator, attempt a password
    ...  change via the specified changer, and verify the outcome matches the expectation.
    [Arguments]  ${creator_type}  ${initial_privilege}  ${changer_type}  ${expected_result}

    # Description of argument(s):
    # creator_type        The role used to create the local user (Local_Admin, LDAP_Admin).
    # initial_privilege   The privilege assigned to the local user at creation (e.g. Administrator, ReadOnly).
    # changer_type        The role attempting the password change (LDAP_User, LDAP_ReadOnly, Local_Admin).
    # expected_result     Expected outcome of the password change attempt (Success or Fail).

    [Setup]  Run Keywords  Redfish.Login  AND
    ...  Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
    ...  Administrator  ${GROUP_NAME}
    [Teardown]  Run Keywords  Run Keyword And Ignore Error  Redfish.Logout  AND
    ...  Redfish.Login  AND
    ...  Cleanup Local User And Restore Session  ${test_local_user}  AND
    ...  Restore LDAP Privilege

    Run Keyword And Ignore Error  Redfish.Delete  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  valid_status_codes=[${HTTP_OK}, ${HTTP_NOT_FOUND}]

    IF  '${creator_type}' == 'Local_Admin'
        Redfish Create User  ${test_local_user}  ${test_user_password}  ${initial_privilege}  ${True}
    ELSE IF  '${creator_type}' == 'LDAP_Admin'
        Redfish.Logout
        Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
        Redfish Create User  ${test_local_user}  ${test_user_password}  ${initial_privilege}  ${True}
        Redfish.Logout
        Redfish.Login
    END

    Verify User Login And Logout  ${test_local_user}  ${test_user_password}

    # Verify User Login And Logout ends with Redfish.Logout — no explicit logout needed before changer login.
    IF  '${changer_type}' == 'LDAP_User'
        Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}

    ELSE IF  '${changer_type}' == 'LDAP_ReadOnly'
        Redfish.Login
        Update LDAP Configuration With LDAP User Role And Group  ${LDAP_TYPE}
        ...  ReadOnly  ${GROUP_NAME}
        Redfish.Logout
        Redfish.Login  ${LDAP_USER}  ${LDAP_USER_PASSWORD}
    ELSE IF  '${changer_type}' == 'Local_Admin'
        Redfish.Login
    END

    ${valid_codes}=  Set Variable If
    ...  '${expected_result}' == 'Success'  [${HTTP_OK}, ${HTTP_NO_CONTENT}]
    ...  [${HTTP_FORBIDDEN}, ${HTTP_UNAUTHORIZED}]
    Redfish.Patch  ${REDFISH_ACCOUNTS_URI}${test_local_user}
    ...  body={'Password': '${new_password}'}
    ...  valid_status_codes=${valid_codes}

    Redfish.Logout

    IF  '${expected_result}' == 'Success'
        Verify User Login And Logout  ${test_local_user}  ${new_password}
        ${orig_status}=  Run Keyword And Return Status
        ...  Redfish.Login  ${test_local_user}  ${test_user_password}
        Should Not Be True  ${orig_status}
        ...  msg=Original password still works after successful password change by ${changer_type}.
    ELSE
        ${new_status}=  Run Keyword And Return Status
        ...  Redfish.Login  ${test_local_user}  ${new_password}
        Should Not Be True  ${new_status}
        ...  msg=${changer_type} should not be able to change the local user password.
        Verify User Login And Logout  ${test_local_user}  ${test_user_password}
    END


Get HTTP Status Of LDAP User Patch
    [Documentation]  Send a PATCH as the LDAP user and return the HTTP status code.
    [Arguments]  ${uri}  ${body}

    # Description of argument(s):
    # uri   Redfish resource URI to patch (e.g. /redfish/v1/AccountService/Accounts/test_user).
    # body  JSON request body.

    ${result}=  Run Process  curl  -k  -s  -o  /dev/null  -w  \%{http_code}
    ...  --connect-timeout  10  --max-time  60  -K  -  -X  PATCH
    ...  -H  Content-Type: application/json  -d  ${body}  ${AUTH_URI}${uri}
    ...  stdin=user = "${LDAP_USER}:${LDAP_USER_PASSWORD}"
    ...  timeout=90s  on_timeout=kill
    Should Be Equal As Integers  ${result.rc}  0
    ...  msg=curl failed (rc=${result.rc}); unable to evaluate the LDAP user request.

    Should Match Regexp  ${result.stdout}  ^\\d{3}$
    ...  msg=curl did not return a valid 3-digit HTTP status code. Got: '${result.stdout}'

    RETURN  ${result.stdout}
