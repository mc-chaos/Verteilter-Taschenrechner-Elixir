*** Settings ***
Documentation     Shared keywords for the OIDC authentication suite.
...
...               The suite drives the real Rauthy login of the web UI on
...               ${BASE_URL} over TLS. The stack's certificate is signed by
...               the project's own root CA, passed as ${CERT}: the API session
...               verifies it through ``verify`` and Chromium pins the CA's
...               public key (SPKI). Certificate checks are never disabled.
...               Credentials come from the environment only and are never
...               logged: the passwords are filled with ``Fill Secret`` and
...               the e-mails are the only values named in the log.
Library           Browser
Library           OperatingSystem
Library           Process
Library           RequestsLibrary

*** Variables ***
${BASE_URL}          %{E2E_BASE_URL=https://localhost:8120}
# Path to the project's root CA (certs/root_ca.crt, scripts/step-ca-init.sh).
# A worktree initializes its own certs; pass it with --variable CERT:<path>
# or set E2E_CA_CERT.
${CERT}              %{E2E_CA_CERT=}
# Tolerant selectors: Rauthy's login markup is not part of this repository,
# so id, name or input type may identify the fields.
${EMAIL_FIELD}       css=#email, input[name="email"], input[type="email"]
# Rauthy renders a hidden password input before the e-mail step; only the
# visible one belongs to the real form.
${PASSWORD_FIELD}    css=input[type="password"]:visible
${LOGIN_FIELD}       css=input[type="email"], input[type="password"]
${CALC_FORM}         css=form#calculator-form
${CONSENT_BUTTON}    css=button:has-text("Authorize"), button:has-text("Allow"), button:has-text("Accept")
${USER_EMAIL}        %{RAUTHY_TEST_USER_EMAIL=test@example.invalid}

*** Keywords ***
Open Browser For Suite
    [Documentation]    Starts one headless Chromium for the suite.
    ...
    ...    Chromium does not read NODE_EXTRA_CA_CERTS (that is Node only):
    ...    the CA reaches it as an SPKI pin, so the chain is still verified,
    ...    against exactly the CA keys the TLS sidecar presents.
    Require Certificate
    Set Environment Variable    NODE_EXTRA_CA_CERTS    ${CERT}
    ${args}=    Ca Spki Pin Arguments
    New Browser    chromium    headless=True    args=${args}
    Set Browser Timeout    30s
    Set Retry Assertions For    10s

Require Certificate
    [Documentation]    Fails clearly instead of running without a trusted CA.
    IF    "${CERT}" == ""
        Fail    No CA certificate: pass --variable CERT:<path> or set E2E_CA_CERT.
    END
    File Should Exist    ${CERT}

Ca Spki Pin Arguments
    [Documentation]    The Chromium pin argument for the served CA chain.
    ...
    ...    test/spki_pins.py derives the SPKI hashes from the live chain and
    ...    verifies that chain against ${CERT} first; a wrong CA yields no pins.
    ${result}=    Run Process    python3    ${CURDIR}/../../spki_pins.py    ${BASE_URL}    ${CERT}
    Should Be Equal As Integers    ${result.rc}    0
    ...    msg=No verified CA chain at ${BASE_URL}: ${result.stderr}
    VAR    @{args}    --ignore-certificate-errors-spki-list=${result.stdout.strip()}
    RETURN    ${args}

Open Fresh Page
    [Documentation]    A new context per test: no cookies of an earlier test.
    New Context
    New Page    ${BASE_URL}

Close Test Context
    [Documentation]    Ends the browser context of the test.
    Close Context

Open Login Page
    [Documentation]    Opens the protected root route and waits for Rauthy's login form.
    Go To    ${BASE_URL}
    Wait For Elements State    ${EMAIL_FIELD}    visible    30s

Submit Credentials
    [Documentation]    Fills the Rauthy login form. Tolerates one-step and two-step variants.
    [Arguments]    ${email}    ${password}
    Fill Email Step    ${email}
    Fill Secret    ${PASSWORD_FIELD}    ${password}
    Press Keys    ${PASSWORD_FIELD}    Enter

Submit Wrong Credentials
    [Documentation]    Fills the login form with a deliberately wrong password value.
    [Arguments]    ${email}    ${wrong_value}
    Fill Email Step    ${email}
    Fill Text    ${PASSWORD_FIELD}    ${wrong_value}
    Press Keys    ${PASSWORD_FIELD}    Enter

Fill Email Step
    [Documentation]    Fills the e-mail and waits for the password field.
    [Arguments]    ${email}
    Fill Text    ${EMAIL_FIELD}    ${email}
    ${password_count}=    Get Element Count    ${PASSWORD_FIELD}
    IF    ${password_count} == 0
        Press Keys    ${EMAIL_FIELD}    Enter
    END
    Wait For Elements State    ${PASSWORD_FIELD}    visible    30s

Login Through Rauthy
    [Documentation]    Logs in through the hosted Rauthy login page.
    [Arguments]    ${email}    ${password}
    Open Login Page
    Submit Credentials    ${email}    ${password}
    Complete Login Or Consent
    Wait For Elements State    ${CALC_FORM}    visible    30s

Complete Login Or Consent
    [Documentation]    Clicks a consent screen if Rauthy renders one.
    Wait Until Keyword Succeeds    30s    500ms    Calculator Or Consent Visible

Calculator Or Consent Visible
    ${consent_count}=    Get Element Count    ${CONSENT_BUTTON}
    IF    ${consent_count} > 0
        Click    ${CONSENT_BUTTON} >> nth=0
        RETURN
    END
    Get Element Count    ${CALC_FORM}    >    0

Login Page Remains Visible
    [Documentation]    The Rauthy login form is still shown and the calculator is not.
    Wait For Elements State    ${EMAIL_FIELD}    visible    30s
    Get Element Count    ${CALC_FORM}    ==    0

Anonymous Api Requires Authentication
    [Documentation]    GET /api/history is answered with 401 for an anonymous client.
    Create Session    anonymous    ${BASE_URL}    verify=${CERT}
    ${response}=    GET On Session    anonymous    /api/history    expected_status=401
    Should Be Equal    ${response.json()}[error]    unauthorized
    ${health}=    GET On Session    anonymous    /api/health    expected_status=200
    Should Be Equal    ${health.json()}[status]    ok
