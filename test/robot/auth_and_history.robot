*** Settings ***
Documentation     Auth flows of the web UI and the per-user history.
...
...               Covers the human directive of 2026-12-21: login, denial
...               without login, logout, a second user after logout and the
...               separation of the history per user. The stack must run on
...               ${BASE_URL} and the Rauthy users must be provisioned.
...               Run: uv run robot --variable BASE_URL:https://localhost:8120
...               --variable CERT:<path to root_ca.crt>
...               --outputdir /tmp/opencode/robot-auth test/robot
...               Credentials: sourced from the environment, never from this file.
Resource          resources/common.resource
Suite Setup       Open Browser For Suite
Suite Teardown    Close Browser
Test Setup        Open Fresh Page
Test Teardown     Close Test Context

*** Test Cases ***
Login As The Test User Reaches The Calculator
    [Documentation]    a) The bootstrapped test user logs in through Rauthy.
    Login Through Rauthy    ${USER_EMAIL}    %RAUTHY_TEST_USER_PASSWORD    # secret stays in the environment
    Get Text    h1    ==    Distributed Calculator

Anonymous Access Is Denied
    [Documentation]    b) Without login neither the calculator nor the API is reachable.
    Wait For Elements State    ${EMAIL_FIELD}    visible    30s
    Get Element Count    ${CALC_BUTTON}    ==    0
    History API Should Require Authentication

Logout Ends The Session
    [Documentation]    c) Logout drops the session; the calculator and the API require a login again.
    Login Through Rauthy    ${USER_EMAIL}    %RAUTHY_TEST_USER_PASSWORD    # secret stays in the environment
    Logout
    Get Element Count    ${CALC_BUTTON}    ==    0
    History API Should Require Authentication

Another User Can Log In After Logout
    [Documentation]    d) After the logout another user logs in in the same browser.
    Login Through Rauthy    ${USER_EMAIL}    %RAUTHY_TEST_USER_PASSWORD    # secret stays in the environment
    Logout
    Login Through Rauthy    ${ADMIN_EMAIL}    %RAUTHY_ADMIN_PASSWORD    # secret stays in the environment
    Get Text    h1    ==    Distributed Calculator

History Is Separated Per User
    [Documentation]    e) The result of one user does not appear in the history of the other.
    ...
    ...                The second login is the admin, and an admin sees every row by
    ...                design (Backend.Calculations.scope/2). The separation is
    ...                therefore asserted on the normal user's view: it must not
    ...                contain the row the admin created after the user's row.
    Login Through Rauthy    ${USER_EMAIL}    %RAUTHY_TEST_USER_PASSWORD    # secret stays in the environment
    Calculate    111    +    222    333
    ${user_ids}=    Get History Ids
    ${user_own_id}=    Get From List    ${user_ids}    0

    Logout
    Login Through Rauthy    ${ADMIN_EMAIL}    %RAUTHY_ADMIN_PASSWORD    # secret stays in the environment
    Calculate    444    +    555    999
    ${admin_ids}=    Get History Ids
    ${admin_own_id}=    Get From List    ${admin_ids}    0

    Logout
    Login Through Rauthy    ${USER_EMAIL}    %RAUTHY_TEST_USER_PASSWORD    # secret stays in the environment
    ${user_ids_again}=    Get History Ids
    Should Contain    ${user_ids_again}    ${user_own_id}
    Should Not Contain    ${user_ids_again}    ${admin_own_id}
