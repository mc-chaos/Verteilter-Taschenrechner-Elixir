*** Settings ***
Documentation     Shared keywords for the Robot auth and history suite.
...
...               The suite drives the real Rauthy login of the web UI on
...               ${BASE_URL}. Credentials come from the environment only and
...               are never logged: the passwords are filled with ``Fill Secret``
...               and the e-mails are the only values named in the log.
Library           Browser
Library           Collections
Library           RequestsLibrary

*** Variables ***
${BASE_URL}          %{E2E_BASE_URL=http://localhost:8120}
# Tolerant selectors: Rauthy's login markup is not part of this repository,
# so id, name or input type may identify the fields (same as the Playwright
# suite in test/e2e/tests/support/auth.js).
${EMAIL_FIELD}       css=#email, input[name="email"], input[type="email"]
# Rauthy renders a hidden password input before the e-mail step; only the
# visible one belongs to the real form.
${PASSWORD_FIELD}    css=input[type="password"]:visible
${CALC_BUTTON}       button:has-text("Calculate")
${CONSENT_BUTTON}    css=button:has-text("Authorize"), button:has-text("Allow"), button:has-text("Accept")
${USER_EMAIL}        %{RAUTHY_TEST_USER_EMAIL=test@example.com}
# The bootstrap admin is the guaranteed admin account of the stack; the
# bootstrapped admin test user can be selected with
# --variable ADMIN_EMAIL:<email> when it is provisioned.
${ADMIN_EMAIL}       %{RAUTHY_ADMIN_EMAIL=admin@localhost}

*** Keywords ***
Open Browser For Suite
    [Documentation]    Starts one headless Chromium for the suite.
    New Browser    chromium    headless=True
    Set Browser Timeout    30s
    Set Retry Assertions For    10s

Open Fresh Page
    [Documentation]    A new context per test: no cookies of an earlier test.
    New Context
    New Page    ${BASE_URL}

Close Test Context
    Close Context

Login Through Rauthy
    [Documentation]    Logs in through the hosted Rauthy login page.
    [Arguments]    ${email}    ${password_environment_variable}
    Go To    ${BASE_URL}
    Wait For Elements State    ${EMAIL_FIELD}    visible    30s
    Fill Text    ${EMAIL_FIELD}    ${email}
    # Two-step variants first ask for the e-mail and only then for the password.
    ${password_count}=    Get Element Count    ${PASSWORD_FIELD}
    IF    ${password_count} == 0
        Press Keys    ${EMAIL_FIELD}    Enter
    END
    Wait For Elements State    ${PASSWORD_FIELD}    visible    30s
    Fill Secret    ${PASSWORD_FIELD}    ${password_environment_variable}
    Press Keys    ${PASSWORD_FIELD}    Enter
    Complete Login Or Consent
    Wait For Elements State    ${CALC_BUTTON}    visible    30s

Complete Login Or Consent
    [Documentation]    Clicks a consent screen if Rauthy renders one.
    Wait Until Keyword Succeeds    30s    500ms    Calculator Or Consent Visible

Calculator Or Consent Visible
    ${consent_count}=    Get Element Count    ${CONSENT_BUTTON}
    IF    ${consent_count} > 0
        Click    ${CONSENT_BUTTON} >> nth=0
        RETURN
    END
    Get Element Count    ${CALC_BUTTON}    >    0

Logout
    [Documentation]    Ends the session; the calculator requires a login again.
    Go To    ${BASE_URL}/auth/logout
    Go To    ${BASE_URL}
    Wait For Elements State    ${EMAIL_FIELD}    visible    30s

Calculate
    [Documentation]    One calculation through the LiveView form.
    [Arguments]    ${left}    ${operator}    ${right}    ${expected}
    Fill Text    input[name="left"]    ${left}
    Select Options By    select[name="operator"]    value    ${operator}
    Fill Text    input[name="right"]    ${right}
    Click    ${CALC_BUTTON}
    Get Text    css=#result    ==    Result: ${expected}
    Get Element Count    css=#error    ==    0

Get History Ids
    [Documentation]    The ids of the caller's history entries, newest first.
    Go To    ${BASE_URL}/api/history
    ${ids}=    Evaluate JavaScript    ${None}    () => JSON.parse(document.body.innerText).map(e => e.id)
    RETURN    ${ids}

History API Should Require Authentication
    [Documentation]    An anonymous request is answered with 401 and a JSON error.
    Create Session    anonymous    ${BASE_URL}
    ${response}=    GET On Session    anonymous    /api/history    expected_status=401
    Should Be Equal    ${response.json()}[error]    authentication required
