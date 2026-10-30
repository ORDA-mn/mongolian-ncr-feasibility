import {
  Column,
  Entity,
  PrimaryColumn,
  BeforeInsert,
  BeforeUpdate,
} from "typeorm";

// Mongolia NCR demo: NDC headroom register (feasibility report Section
// 5.1, ndc_headroom_register table) — see docs/DEVELOPMENT_LOG.md Phase 2. Singleton row
// keyed by periodId; ndcTargetTco2e / domesticReserveRingFenceTco2e are
// seeded from the report's figures (56.6M / 24.7M tCO2e) but those are
// ILLUSTRATIVE, not sourced — the report contradicts itself on both (the
// ring-fence appears as 17.15M elsewhere, and 56.6M is a BAU cap rather
// than a target; see the comment block above DEFAULT_NDC_TARGET_TCO2E in
// ca.service.ts). They are stored
// as editable configuration, not hardcoded into CaService's business
// logic — labeled "Prototype Configuration Parameter" in the UI, and
// editable there by Authority-designated users, both per the report's
// own "as configured" framing and because it doubles as the only
// realistic way to demo the ring-fence blocking exception at demo credit
// scale. remainingHeadroomTco2e is intentionally not persisted here —
// it's computed on read in CaService to avoid stale-drift bugs.
export const NDC_HEADROOM_SINGLETON_PERIOD_ID = "NDC-2035";

@Entity()
export class NdcHeadroomRegisterEntity {
  @PrimaryColumn({ type: "text" })
  periodId: string;

  @Column({ type: "bigint" })
  ndcTargetTco2e: number;

  @Column({ type: "bigint" })
  domesticReserveRingFenceTco2e: number;

  @Column({ type: "bigint", default: 0 })
  totalCaDebitsTco2e: number;

  @Column({ type: "bigint" })
  lastUpdatedTimestamp: number;

  // Phase 4.3: distinct from lastUpdatedTimestamp (which also updates on
  // manual Authority edits) — set only when ndcTargetTco2e/
  // domesticReserveRingFenceTco2e were populated from the fake NDC
  // tracking/GHG inventory responder, so the UI can show provenance.
  @Column({ type: "bigint", nullable: true })
  lastSyncedAt?: number;

  @Column({ type: "text", nullable: true })
  syncSource?: string;

  @BeforeInsert()
  @BeforeUpdate()
  setLastUpdatedTimestamp() {
    this.lastUpdatedTimestamp = new Date().getTime();
  }
}
