#!/usr/bin/env python3
"""Backdate the 5 real JCM projects' displayed timestamps to real (or
realistically-estimated) historical dates, instead of the wall-clock time
scripts/seed-demo-data-jcm.sh actually ran at.

Why this exists: documentManagement/add always hardcodes createdTime/
updatedTime to `new Date().getTime()` server-side (see
document-management.service.ts) with no override field in any request
DTO — same for ActivityEntity's @BeforeInsert/@BeforeUpdate hooks. So the
only way to make the "Activity Timeline" (audit_entity.createdTime) and
"Verification Phase Forms" (activity_entity.updatedTime, exposed as
activityLastUpdatedDate) show real dates is a direct SQL UPDATE pass
after seeding.

Run this AFTER scripts/seed-demo-data-jcm.sh has completed against a
freshly reseeded stack:

    python3 scripts/backdate-jcm-dates.py

Real completion dates below are sourced from context/jcm-mongolia-projects/
(see each project's summary.md and PDD/Validation/Monitoring/Verification
report text) — the same dates already embedded in that project's document
content fields (completionDate, b_completionDate, etc.) in
scripts/seed-demo-data-jcm.sh, kept consistent here. Where JCM's own
process doesn't have a real equivalent to one of this platform's stages
(there's no real-world "INF" or a separately-dated "IC approves PDD"
step), a small, realistic offset from the nearest known real date is used
instead — see build_events() below for exactly which fields are real vs.
estimated.
"""
import subprocess
import sys
from datetime import datetime, timedelta, timezone


def epoch_ms(date_str, offset_days=0):
    dt = datetime.strptime(date_str, "%Y-%m-%d").replace(tzinfo=timezone.utc)
    dt = dt + timedelta(days=offset_days)
    return int(dt.timestamp() * 1000)


def psql(sql):
    r = subprocess.run(
        ["docker", "exec", "db", "psql", "-U", "root", "-d", "carbondev", "-t", "-A", "-c", sql],
        capture_output=True, text=True,
    )
    if r.returncode != 0:
        print("SQL FAILED:", sql[:200], file=sys.stderr)
        print(r.stderr, file=sys.stderr)
        sys.exit(1)
    return r.stdout.strip()


def build_events(pdd_completion, val_completion, cycles):
    """cycles: list of (mon_completion, ver_completion) real dates, one per
    real monitoring/verification cycle, in chronological order (cycle 1
    first). pdd_completion/val_completion are real dates too (from the
    project's PDD revision date and Validation Report completion date).

    REAL: pdd_completion, val_completion, every cycle's mon_completion and
    ver_completion (these match the dates already in each document's
    content fields).
    ESTIMATED (no real JCM equivalent exists for this platform-specific
    stage): INF submission/approval (30/25 days before PDD), PDD IC/DNA
    approval (2/4 days after PDD), validation authorisation (10 days
    after Validation Report), monitoring IC approval (2 days after
    Monitoring Report), verification DNA approval/credit issuance (10
    days after Verification Report) — all small, realistic administrative
    turnaround offsets anchored to the nearest real date, chosen to never
    invert real ordering even on this dataset's tightest real gap (MN005's
    6-day monitoring-to-verification-completion window).
    """
    events = []
    events.append(("PENDING", epoch_ms(pdd_completion, -30)))
    events.append(("APPROVED", epoch_ms(pdd_completion, -25)))
    events.append(("PDD_SUBMITTED", epoch_ms(pdd_completion, 0)))
    events.append(("PDD_APPROVED_BY_CERTIFIER", epoch_ms(pdd_completion, 2)))
    events.append(("PDD_APPROVED_BY_DNA", epoch_ms(pdd_completion, 4)))
    events.append(("VALIDATION_REPORT_SUBMITTED", epoch_ms(val_completion, 0)))
    events.append(("AUTHORISED", epoch_ms(val_completion, 10)))
    events.append(("CREDITS_AUTHORISED", epoch_ms(val_completion, 10)))

    for mc, vc in cycles:
        events.append(("MONITORING_REPORT_SUBMITTED", epoch_ms(mc, 0)))
        events.append(("MONITORING_REPORT_APPROVED", epoch_ms(mc, 2)))
        events.append(("VERIFICATION_REPORT_SUBMITTED", epoch_ms(vc, 0)))
        events.append(("VERIFICATION_REPORT_APPROVED", epoch_ms(vc, 10)))
        events.append(("CREDITS_ISSUED", epoch_ms(vc, 10)))

    docs = [
        ("INF", epoch_ms(pdd_completion, -30), epoch_ms(pdd_completion, -25)),
        ("PDD", epoch_ms(pdd_completion, 0), epoch_ms(pdd_completion, 4)),
        ("VALIDATION", epoch_ms(val_completion, 0), epoch_ms(val_completion, 10)),
    ]
    for mc, vc in cycles:
        docs.append(("MONITORING", epoch_ms(mc, 0), epoch_ms(mc, 2)))
        docs.append(("VERIFICATION", epoch_ms(vc, 0), epoch_ms(vc, 10)))

    activities = [(epoch_ms(mc, 0), epoch_ms(vc, 10)) for mc, vc in cycles]

    project_create = epoch_ms(pdd_completion, -30)
    project_update = epoch_ms(cycles[-1][1], 10)

    return events, docs, activities, project_create, project_update


# refId -> (pdd_completion, val_completion, [(mon_completion, ver_completion), ...])
PROJECT_DATES = {
    # refIds shift whenever the project list changes, because they are just a
    # running sequence over every project ever created. Two removals have moved
    # them so far: MN001 (dropped at the JCM secretariat's request) and the
    # invented "Erdenet Solar Power JCM Project" that used to be seeded first by
    # scripts/seed-demo-data.sh and occupied 0001 — removed after the
    # secretariat's review flagged the registry's JCM project information as
    # incorrect. With no fictional project ahead of them, the five real projects
    # now start at 0001. Keep this map in step with the order projects are
    # seeded in seed-demo-data-jcm.sh.
    "0001": ("2017-07-20", "2017-10-31", [  # MN005 (was 0002)
        ("2019-02-14", "2019-02-20"),
    ]),
    "0002": ("2015-06-19", "2015-06-27", [  # MN002 (was 0003)
        ("2016-06-01", "2016-09-15"),
        ("2018-07-01", "2018-10-01"),
        ("2021-02-01", "2021-04-01"),
    ]),
    "0003": ("2017-04-06", "2017-05-15", [  # MN003 (was 0004)
        ("2018-07-01", "2018-10-01"),
        ("2021-06-01", "2022-01-15"),
        ("2025-06-01", "2026-04-01"),
    ]),
    "0004": ("2017-05-15", "2017-05-20", [  # MN004 (was 0005)
        ("2017-09-01", "2017-10-15"),
        ("2021-06-01", "2025-01-15"),
        ("2025-06-01", "2026-04-01"),
    ]),
    "0005": ("2019-05-01", "2019-06-01", [  # MN006 (was 0006)
        ("2021-01-15", "2021-03-01"),
        ("2025-06-01", "2026-04-01"),
    ]),
}


def main():
    for ref_id, (pdd_c, val_c, cycles) in PROJECT_DATES.items():
        events, docs, activities, proj_create, proj_update = build_events(pdd_c, val_c, cycles)
        print(f"=== {ref_id} ===", file=sys.stderr)

        audit_ids = [x for x in psql(
            f'SELECT id FROM audit_entity WHERE "refId" = \'{ref_id}\' ORDER BY id'
        ).splitlines() if x]
        if len(audit_ids) != len(events):
            print(f"  MISMATCH audit rows: db={len(audit_ids)} expected={len(events)} "
                  f"(did seed-demo-data-jcm.sh run cleanly against a fresh stack?)", file=sys.stderr)
            sys.exit(1)
        for aid, (_, ms) in zip(audit_ids, events):
            psql(f'UPDATE audit_entity SET "createdTime" = {ms} WHERE id = {aid}')
        print(f"  audit_entity: {len(audit_ids)} rows updated", file=sys.stderr)

        doc_ids = [x for x in psql(
            f'SELECT id FROM document_entity WHERE "programmeId" = \'{ref_id}\' ORDER BY id'
        ).splitlines() if x]
        if len(doc_ids) != len(docs):
            print(f"  MISMATCH document rows: db={len(doc_ids)} expected={len(docs)}", file=sys.stderr)
            sys.exit(1)
        for did, (_, created_ms, updated_ms) in zip(doc_ids, docs):
            psql(f'UPDATE document_entity SET "createdTime" = {created_ms}, "updatedTime" = {updated_ms} WHERE id = {did}')
        print(f"  document_entity: {len(doc_ids)} rows updated", file=sys.stderr)

        act_ids = [x for x in psql(
            f'SELECT id FROM activity_entity WHERE "projectRefId" = \'{ref_id}\' ORDER BY id'
        ).splitlines() if x]
        if len(act_ids) != len(activities):
            print(f"  MISMATCH activity rows: db={len(act_ids)} expected={len(activities)}", file=sys.stderr)
            sys.exit(1)
        for actid, (created_ms, updated_ms) in zip(act_ids, activities):
            psql(f'UPDATE activity_entity SET "createdTime" = {created_ms}, "updatedTime" = {updated_ms} WHERE id = {actid}')
        print(f"  activity_entity: {len(act_ids)} rows updated", file=sys.stderr)

        psql(f'UPDATE project_entity SET "createTime" = {proj_create}, "updateTime" = {proj_update}, "txTime" = {proj_update} WHERE "refId" = \'{ref_id}\'')
        print(f"  project_entity updated", file=sys.stderr)

    print("DONE", file=sys.stderr)


if __name__ == "__main__":
    main()
