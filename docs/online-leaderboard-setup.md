# Online leaderboard: AWS setup guide

The game can show a public, worldwide top 50 for Normal and Hard next to the
scores saved on each device. The code is all in this repository; this guide is
what you do once in your AWS account to switch it on. It takes about 20 minutes
and needs no CloudFront: the game on GitHub Pages talks to the API directly.

Everything can be done in the AWS web console (Part A); a command-line
alternative is in the appendix. Until you finish step 4, nothing changes for
players. With no API address set,
the game hides the online board and works exactly as before.

## What gets created

```
Browser (GitHub Pages or pasqualetto.tech)
   │  GET /scores?mode=normal      POST /scores
   ▼
API Gateway HTTP API  ── CORS: only your sites; whole API capped at 10 requests/s
   ▼
Lambda "LeaderboardFunction" (Python, backend/src)
   │  checks every score, rate-limits each visitor
   ▼
DynamoDB table "ScoresTable"
```

All of it is one CloudFormation stack called `planet-merge-leaderboard`, made
from `backend/console/leaderboard.yaml` in the console, or from the
equivalent AWS SAM template `backend/template.yaml` on the command line.

**Why a database and not a JSON file in S3:** a browser that can write to S3
can also overwrite or delete the whole file. The Lambda is the only thing that
can write to the table, and it checks every score first.

**What the Lambda checks** (each limit is a stack parameter you can change):

| Check | Default |
| --- | --- |
| Mode is `normal` or `hard`; tier is a real body | always |
| Score above 0 and at most `MaxScoreNormal` / `MaxScoreHard` | 250,000 |
| Score no faster than `MaxPointsPerSecond` × run time + 1,000 | 40 points/s (bots make about 9) |
| A body bigger than Ice world needs at least its merge points | always |
| Name: letters, digits, space, `-` `_`, 12 characters, no rude words (EN + PT) | always |
| Scores per visitor (IP) per hour, `SubmitsPerHour` | 20 |

Visitors' IP addresses are never stored, only a salted hash that DynamoDB
deletes again within two hours. Be honest with yourself about the limits: any
browser game's scores can be faked by someone determined enough to replay the
request by hand. These checks stop casual cheating and junk, and step 6 shows
how to remove anything that slips through.

## What it costs

At a hobby game's traffic this is free or a few cents a month.

- **DynamoDB:** the table uses 10 read and 10 write units, inside the
  always-free 25 + 25 units and 25 GB.
- **Lambda:** always free for the first 1 million requests a month.
- **API Gateway HTTP API:** about US$1 per million requests (free for 12 months
  on accounts that still have the older free tier). 10,000 board views a month
  is about one cent.
- **CloudWatch Logs:** kept 14 days; a few KB a day.

The API refuses more than 10 requests a second in total, so a flood of traffic
can't run up a large bill. Still do step 0.

## 0. Set a budget alert (2 minutes, recommended)

AWS console → **Billing and Cost Management → Budgets → Create budget** →
"Zero spend budget" or a monthly budget of US$5 with an email alert. You'll
hear about any surprise long before it matters.

## If AWS says your account is pending verification

A new account can't create Lambda functions, API Gateway APIs or DynamoDB
tables until AWS finishes activating it. You may see "Your account is pending
verification", "SubscriptionRequiredException" or "The AWS Access Key Id needs
a subscription for the service", or CloudShell may refuse to open. Nothing in
this guide works until that clears, and there's nothing to fix on our side.

1. Check the email address of the account for a message from AWS asking you to
   confirm something, and finish it.
2. Console → your name (top right) → **Account**: make sure the contact
   details and phone number are filled in.
3. **Billing and Cost Management → Payment methods**: make sure a valid card
   is there and verified. A failed card check is the most common reason
   activation stalls; AWS may place a small temporary charge to test it.
4. If it's still pending after 24 hours, open a free support case: console →
   **?** (top right) → **Support Center → Create case → Account and billing**,
   topic "Account", category "Activation". If you can't reach Support Center,
   use the [AWS account and billing support form](https://support.aws.amazon.com/#/contacts/one-support).
   Say the account was created more than 5 days ago and is still pending
   verification.

If a service instead says it isn't available on the **Free plan**, upgrading
the account to the Paid plan removes that limit (your free credits and the
always-free amounts still apply). Do step 0 first if you upgrade.

## Part A: deploy from the AWS console (no command line)

You need two files:

- `leaderboard.yaml`: the CloudFormation template (in the repo at
  `backend/console/leaderboard.yaml`).
- `leaderboard-lambda.zip`: the Lambda code. Every CI build attaches it as the
  **leaderboard-lambda** artifact (Actions → Build web → latest run →
  Artifacts), or build it with `python backend/tools/make_zip.py`.

Both are also in the Drive folder next to this guide.

### Step 1. Create the stack

1. Pick your region at the top right of the console. Use the same one as your
   portfolio's S3 bucket; `us-east-1` (N. Virginia) is the cheapest, and
   `sa-east-1` (São Paulo) is closest to Brazil but costs a little more.
2. Go to **CloudFormation → Stacks → Create stack → With new resources
   (standard)**.
3. **Prerequisite**: "Choose an existing template". **Specify template**:
   "Upload a template file" → choose `leaderboard.yaml` → **Next**.
4. **Stack name**: `planet-merge-leaderboard`. **Parameters**: leave the
   defaults, except type any long random text into **IpSalt**. → **Next**.
5. **Configure stack options**: change nothing. At the bottom, tick
   **"I acknowledge that AWS CloudFormation might create IAM resources."** →
   **Next**.
6. **Review** → **Submit**.

After a minute or two the stack shows **CREATE_COMPLETE**. Open its
**Outputs** tab and copy the three values:

| Output | Example | Used in |
| --- | --- | --- |
| ApiUrl | `https://abc123xyz.execute-api.us-east-1.amazonaws.com` | steps 3 and 4 |
| FunctionName | `planet-merge-leaderboard-LeaderboardFunction-AbC123` | step 2 |
| TableName | `planet-merge-leaderboard-ScoresTable-XyZ789` | step 6 |

If it shows **ROLLBACK_COMPLETE** instead, open the **Events** tab: the first
red "CREATE_FAILED" line says why. A message about subscription or
verification means the account isn't active yet (see above). Delete the failed
stack and create it again once that's fixed.

### Step 2. Upload the game's code to the function

The stack starts the function with placeholder code. To put the real code in:

1. **Lambda → Functions** → click the function named in **FunctionName**.
2. **Code** tab → **Upload from** (right side) → **.zip file** → **Upload** →
   choose `leaderboard-lambda.zip` → **Save**.
3. Below the editor, **Runtime settings** should say Runtime **Python 3.14**
   and Handler **index.handler**. Leave them.

### Step 3. Check it works

Open `<ApiUrl>/scores?mode=normal` in a browser tab, for example
`https://abc123xyz.execute-api.us-east-1.amazonaws.com/scores?mode=normal`. You
should see:

```
{"mode":"normal","scores":[]}
```

`{"error":"code_not_uploaded"}` means step 2 hasn't been saved yet.

To try posting a score, on the function's page open the **Test** tab →
**Create new event**, name it `post-score`, paste this as the event JSON and
click **Test**:

```json
{
  "requestContext": {"http": {"method": "POST", "sourceIp": "203.0.113.1"}},
  "body": "{\"mode\":\"normal\",\"name\":\"Test\",\"score\":120,\"tier\":3,\"seconds\":90}"
}
```

The result should show `"statusCode": 201`. Reload the browser tab (allow up to 15 seconds) and
"Test" is on the board. Delete it afterwards (step 6).

## Step 4. Point the game at the API

> **Already done (2026-12-10):** the stack is deployed in us-east-1 and its
> ApiUrl, `https://06xh8abwt1.execute-api.us-east-1.amazonaws.com`, is the
> default in `.github/workflows/build.yml`. The repository variable below only
> overrides it.

1. GitHub → the `planet-merge` repository → **Settings → Secrets and variables
   → Actions → Variables → New repository variable**.
2. Name `LEADERBOARD_API_URL`, value your ApiUrl (no trailing slash needed).
3. **Actions → Build web → Run workflow** on `main` (or just merge the next PR).

The build writes the address into the game, and the Pages deploy goes live.
Open the game: **Highscores** now has **This device / Online** buttons, and game
over says the name and score go to the public board.

To try it from the Godot editor, set **Project Settings → Planet Merge →
Leaderboard → Api Url** (turn on Advanced Settings to see it), but don't commit
that change; the repository variable is the one source of truth.

## Step 5. When the game moves to pasqualetto.tech (later, with CloudFront)

- The API already allows `https://pasqualetto.tech` and `www`. To add another
  address (say `https://play.pasqualetto.tech`), add it to the
  **AllowedOrigins** parameter as in step 7, comma-separated.
- If the game page gets a Content-Security-Policy, its `connect-src` must
  include the API, e.g. `connect-src 'self' https://abc123xyz.execute-api.us-east-1.amazonaws.com`.
  The portfolio's own pages don't need it; only the page that runs the game.
- Optional: a custom domain such as `api.pasqualetto.tech` (API Gateway →
  Custom domain names, with an ACM certificate and a Cloudflare CNAME, DNS
  only). Then update `LEADERBOARD_API_URL` and the CSP to match.

## Step 6. Look after the board

**In the console:** **DynamoDB → Tables** → your TableName → **Explore table
items**. Scores are the items whose `pk` is `MODE#normal` or `MODE#hard` (the
`RATE#…` items are the hourly rate-limit counters and delete themselves). To
find a score, choose **Query**, set `pk` to `MODE#normal`, tick **Sort
descending**, and **Run**. Tick the bad ones → **Actions → Delete items**.
Players see the change within about 30 seconds.

**From a terminal (once you have the AWS CLI or CloudShell):** the admin
script in `backend/` does the same in one line:

```bash
T=planet-merge-leaderboard-ScoresTable-XXXXXXXX   # your TableName output
python tools/admin.py --table $T list normal            # top 50 with ids
python tools/admin.py --table $T delete normal 3f9c0a1b2c4d
python tools/admin.py --table $T delete-name hard "Cheater"
python tools/admin.py --table $T clear normal           # asks first
```

To see rejected or failed requests: **CloudWatch → Log groups →
/aws/lambda/planet-merge-leaderboard-LeaderboardFunction-…**. Each refused
score is logged with its reason (`too_fast`, `name_rejected`, …).

## Step 7. Change a limit or update the code

- **A limit** (max score, points per second, scores per hour, allowed sites):
  **CloudFormation → planet-merge-leaderboard → Update → Use existing
  template → Next**, change the parameter, then **Next → Next →** tick the IAM
  acknowledgement **→ Submit**. Your uploaded code stays as it is.
- **The code** (for example a new rude word in `backend/src/rules.py`): build
  a new zip (or take it from the latest CI run) and upload it as in step 2.
  Run the tests first: `pip install -r backend/requirements-dev.txt && python -m pytest backend/tests`.

## Step 8. Turn it off

- **Hide it in the game:** remove the default ApiUrl from
  `.github/workflows/build.yml` (and any `LEADERBOARD_API_URL` variable) and
  re-run the build. Local highscores keep working.
- **Remove it from AWS:** **CloudFormation → planet-merge-leaderboard →
  Delete** (or `sam delete --stack-name planet-merge-leaderboard`). The scores table is kept on purpose (so a mistake can't wipe the board);
  delete it in the DynamoDB console if you really want it gone.

## Troubleshooting

| What you see | Likely cause |
| --- | --- |
| Game says "Couldn't reach the online board" | Wrong `LEADERBOARD_API_URL`, or the page's address isn't in `AllowedOrigins` (look for a CORS error in the browser console). |
| `curl` works, the browser doesn't | CORS: the origin must match exactly, `https://` and no trailing slash. |
| "That name isn't allowed online" | The rude-word filter matched; edit the lists in `rules.py` if it's a false alarm. |
| `{"message":"Too Many Requests"}` | The API-wide 10 requests/s cap; raise `ThrottlingRateLimit` in `template.yaml`. |
| `{"error":"rate_limited"}` | One visitor posted more than `SubmitsPerHour` scores this hour. |
| `{"error":"code_not_uploaded"}` | The zip wasn't uploaded and saved in step 2. |
| `{"message":"Internal Server Error"}` | The function crashed: check its CloudWatch log. Usually the handler isn't `index.handler` or the zip has a folder inside it instead of the .py files at the top. |
| Stack fails with "subscription" or "verification" | The account isn't activated yet; see "If AWS says your account is pending verification". |
| Stack fails with "not authorized" | Your user can't create IAM roles, Lambda, API Gateway or DynamoDB; sign in as the account owner or an admin user. |

## Appendix: deploy from a terminal with AWS SAM

This does the same as Part A in one command, and is handy for later updates.

**Option A: AWS CloudShell (nothing to install, needs an activated account).** In the AWS
console, pick the region you want at the top right (use the same one as your
portfolio's S3 bucket; `us-east-1` is the cheapest, `sa-east-1` São Paulo is
closest to Brazil but costs a bit more), then click the CloudShell icon
(`>_`) in the top bar. CloudShell already has the AWS CLI, SAM CLI, Python
and git, and is signed in as you.

**Option B: your own computer.** Install the
[AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
and the [SAM CLI](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/install-sam-cli.html),
then sign in with `aws configure sso` (or `aws configure` with an access key of
an IAM user that has admin rights; never use root account keys).

Either way, check you're signed in:

```bash
aws sts get-caller-identity
```

### Get the code

```bash
git clone https://github.com/luizpasqualetto/planet-merge.git
cd planet-merge/backend
```

(On your own computer you can use your existing clone instead.)

### Deploy

```bash
sam deploy --guided
```

No `sam build` is needed: the function has no dependencies beyond boto3,
which Lambda already provides, so `sam deploy` zips `backend/src` as it is
(and doesn't need Python 3.14 on your machine). It asks a few questions;
these answers work:

| Question | Answer |
| --- | --- |
| Stack Name | `planet-merge-leaderboard` (Enter) |
| AWS Region | your region, e.g. `us-east-1` |
| Parameter AllowedOrigins | Enter (keeps `https://luizpasqualetto.github.io,https://pasqualetto.tech,https://www.pasqualetto.tech`) |
| Parameter MaxScoreNormal / MaxScoreHard / MaxPointsPerSecond / SubmitsPerHour | Enter for each |
| Parameter IpSalt | type any long random text (it is not shown again) |
| Confirm changes before deploy | `y` |
| Allow SAM CLI IAM role creation | `y` |
| Disable rollback | `n` |
| LeaderboardFunction has no authentication. Is this okay? | `y` (each time it asks: anyone may read and post scores; the Lambda checks them) |
| Save arguments to configuration file | `y` |

Review the change set it prints (an API, a function, a role, a table, a log
group) and answer `y`. After a minute or two it prints **Outputs**:

```
Key     ApiUrl
Value   https://abc123xyz.execute-api.us-east-1.amazonaws.com
Key     TableName
Value   planet-merge-leaderboard-ScoresTable-XXXXXXXX
```

Copy both. You can find them again any time under **CloudFormation → Stacks →
planet-merge-leaderboard → Outputs**.

### Check it works

Replace the address with your ApiUrl:

```bash
API=https://abc123xyz.execute-api.us-east-1.amazonaws.com
curl "$API/scores?mode=normal"
# {"mode":"normal","scores":[]}

curl -X POST "$API/scores" -H 'content-type: application/json' \
  -d '{"mode":"normal","name":"Test","score":120,"tier":3,"seconds":90}'
# {"id":"...","rank":1,"name":"Test","mode":"normal"}
```

Delete that test score afterwards (step 6).

With a terminal, updating later is `sam deploy` (code and limits together) or
`sam deploy --parameter-overrides MaxPointsPerSecond=60` for one limit.
Don't mix the two ways on the same stack: a stack made in Part A is updated in
the console, a stack made with SAM is updated with SAM.
