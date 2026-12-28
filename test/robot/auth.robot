*** Settings ***
Documentation     OIDC authentication flows of the web UI through Rauthy.
...
...               Covers the positive login of the bootstrapped test user,
...               the redirect of an anonymous browser to Rauthy, the
...               rejection of wrong credentials and the anonymous API 401.
...               The stack must run on ${BASE_URL}; credentials come from the
...               environment only (RAUTHY_TEST_USER_EMAIL,
...               RAUTHY_TEST_USER_PASSWORD).
...
...               Run: uv run robot --variable CERT:<path to root_ca.crt>
...               --outputdir /tmp/opencode/robot-auth test/robot
Resource          resources/common.resource
Suite Setup       Open Browser For Suite
Suite Teardown    Close Browser
Test Setup        Open Fresh Page
Test Teardown     Close Test Context
Test Tags         auth    oidc

*** Test Cases ***
Anonymous Browser Is Redirected To Rauthy Login
    [Documentation]    An anonymous / request ends on Rauthy's authorization endpoint.
    Open Login Page
    Get Url    contains    /auth/v1/oidc/authorize
    Get Element Count    ${CALC_FORM}    ==    0

Bootstrapped Test User Logs In Through Rauthy
    [Documentation]    The test user logs in through Rauthy and reaches the calculator.
    Login Through Rauthy    ${USER_EMAIL}    %RAUTHY_TEST_USER_PASSWORD
    Get Text    h1    ==    Distributed Calculator
    Get Element Count    ${CALC_FORM}    ==    1

Wrong Credentials Are Rejected By Rauthy
    [Documentation]    A wrong password grants no session; the calculator stays closed.
    Open Login Page
    Submit Wrong Credentials    ${USER_EMAIL}    synthetic-wrong-password-for-negative-test
    Wait For Elements State    text=Invalid credentials    visible    30s
    Login Page Remains Visible
    Get Url    contains    /auth/v1/oidc/authorize
    Go To    ${BASE_URL}
    Wait For Elements State    ${EMAIL_FIELD}    visible    30s
    Get Element Count    ${CALC_FORM}    ==    0

Anonymous Api Is Protected
    [Documentation]    The protected JSON API answers 401 while /api/health stays public.
    Anonymous Api Requires Authentication
