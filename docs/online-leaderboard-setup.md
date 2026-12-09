# Online leaderboard: AWS setup guide

The game can show a public, worldwide top 50 for Normal and Hard next to the
scores saved on each device. The code is all in this repository; this guide is
what you do once in your AWS account to switch it on. It takes about 20 minutes
and needs no CloudFront: the game on GitHub Pages talks to the API directly.

Until you finish step 5, nothing changes for players. With no API address set,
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

All of it is one AWS SAM template, `backend/template.yaml`, deployed as one
CloudFormation stack called `planet-merge-leaderboard`.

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
request by hand. These checks stop casual cheating and junk, and step 7 shows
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

## 1. Pick where to run the deploy

**Option A: AWS CloudShell (recommended, nothing to install).** In the AWS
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

## 2. Get the code

```bash
git clone https://github.com/luizpasqualetto/planet-merge.git
cd planet-merge/backend
```

(On your own computer you can use your existing clone instead.)

## 3. Deploy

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

## 4. Check it works

Replace the address with your ApiUrl:

```bash
API=https://abc123xyz.execute-api.us-east-1.amazonaws.com
curl "$API/scores?mode=normal"
# {"mode":"normal","scores":[]}

curl -X POST "$API/scores" -H 'content-type: application/json' \
  -d '{"mode":"normal","name":"Test","score":120,"tier":3,"seconds":90}'
# {"id":"...","rank":1,"name":"Test","mode":"normal"}
```

Delete that test score afterwards (step 7).

## 5. Point the game at the API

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

## 6. When the game moves to pasqualetto.tech (later, with CloudFront)

- The API already allows `https://pasqualetto.tech` and `www`. To add another
  address (say `https://play.pasqualetto.tech`), redeploy with
  `sam deploy --parameter-overrides 'AllowedOrigins="https://luizpasqualetto.github.io,https://pasqualetto.tech,https://www.pasqualetto.tech,https://play.pasqualetto.tech"'`.
- If the game page gets a Content-Security-Policy, its `connect-src` must
  include the API, e.g. `connect-src 'self' https://abc123xyz.execute-api.us-east-1.amazonaws.com`.
  The portfolio's own pages don't need it; only the page that runs the game.
- Optional: a custom domain such as `api.pasqualetto.tech` (API Gateway →
  Custom domain names, with an ACM certificate and a Cloudflare CNAME, DNS
  only). Then update `LEADERBOARD_API_URL` and the CSP to match.

## 7. Look after the board

Use the admin script from the `backend` folder (CloudShell or your computer):

```bash
pip install --user boto3        # CloudShell already has it
T=planet-merge-leaderboard-ScoresTable-XXXXXXXX   # your TableName output

python tools/admin.py --table $T list normal            # top 50 with ids
python tools/admin.py --table $T delete normal 3f9c0a1b2c4d
python tools/admin.py --table $T delete-name hard "Cheater"
python tools/admin.py --table $T clear normal           # asks first
```

Players see the change within about 30 seconds. You can also browse and delete
items in the console: **DynamoDB → Tables → your table → Explore table items**
(scores are the items whose `pk` is `MODE#normal` or `MODE#hard`).

To see rejected or failed requests: **CloudWatch → Log groups →
/aws/lambda/planet-merge-leaderboard-LeaderboardFunction-…**. Each refused
score is logged with its reason (`too_fast`, `name_rejected`, …).

## 8. Change a limit or update the code

Edit `backend/src`, or change a parameter, then from `backend/`:

```bash
sam deploy                                                # uses saved answers
sam deploy --parameter-overrides MaxPointsPerSecond=60    # change one limit
```

The rude-word lists are at the top of `backend/src/rules.py`. Run the tests
before deploying: `pip install -r requirements-dev.txt && python -m pytest tests`.

## 9. Turn it off

- **Hide it in the game:** delete the `LEADERBOARD_API_URL` variable and re-run
  the build. Local highscores keep working.
- **Remove it from AWS:** `sam delete --stack-name planet-merge-leaderboard`.
  The scores table is kept on purpose (so a mistake can't wipe the board);
  delete it in the DynamoDB console if you really want it gone.

## Troubleshooting

| What you see | Likely cause |
| --- | --- |
| Game says "Couldn't reach the online board" | Wrong `LEADERBOARD_API_URL`, or the page's address isn't in `AllowedOrigins` (look for a CORS error in the browser console). |
| `curl` works, the browser doesn't | CORS: the origin must match exactly, `https://` and no trailing slash. |
| "That name isn't allowed online" | The rude-word filter matched; edit the lists in `rules.py` if it's a false alarm. |
| `{"message":"Too Many Requests"}` | The API-wide 10 requests/s cap; raise `ThrottlingRateLimit` in `template.yaml`. |
| `{"error":"rate_limited"}` | One visitor posted more than `SubmitsPerHour` scores this hour. |
| `sam deploy` complains about packaging `src/` | Run `sam build` first, then `sam deploy` (on your own computer this needs Python 3.14, or `sam build --use-container` with Docker). |
| `sam deploy` says the bucket/role is not allowed | Your user lacks permissions to create IAM roles, Lambda, API Gateway and DynamoDB; use an admin user. |
