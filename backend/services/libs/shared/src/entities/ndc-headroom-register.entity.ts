import {
  Column,
  Entity,
  PrimaryColumn,
  BeforeInsert,
  BeforeUpdate,
} from "typeorm";

// Mongolia NCR demo: NDC headroom register (feasibility report Section
// 5.1, ndc_headroom_register table) — see PLAN.md Phase 2. Singleton row
// keyed by periodId; ndcTargetTco2e / domesticReserveRingFenceTco2e are
// the report's real NDC 3.0 figures (56.6M / 24.7M tCO2e) but are stored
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

  @BeforeInsert()
  @BeforeUpdate()
  setLastUpdatedTimestamp() {
    this.lastUpdatedTimestamp = new Date().getTime();
  }
}
