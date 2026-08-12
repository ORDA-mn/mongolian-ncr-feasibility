import { Module } from "@nestjs/common";
import { SharedModule } from "@app/shared";
import { CoreModule } from "@app/core";
import { FakeCadTrustController } from "./cadtrust.controller";
import { FakeJcmController } from "./jcm.controller";
import { FakeNdcGhgController } from "./ndc-ghg.controller";
import { FakeKycController } from "./kyc.controller";
import { FakeMrvGatewayController } from "./mrv.controller";
import { FakeDanController } from "./dan.controller";
import { FakeKhurController } from "./khur.controller";

// Mongolia NCR demo Phase 4: a single container standing in for every
// external system gated on real credentials Mongolia doesn't have yet
// (JCM/JCMA, CAD Trust, NDC/GHG tracking, KYC sanctions, MRV gateway) —
// see docs/PLAN.md Phase 4. One controller per system, added incrementally per
// subphase; all share this one module/container rather than each getting
// its own. Imports CoreModule/SharedModule only to satisfy buildNestApp's
// UtilModule requirement (see server.ts) — none of these fake-responder
// controllers touch the national registry's own database.
//
// DAN (national identity/auth SSO) and KHUR (state data exchange bus) were
// added later, during COP_UPDATES.md triage, as candidate national
// integrations — see docs/COP_UPDATES_RESPONSE.md. Not wired into any live
// flow yet, same "callable stand-in" status as the rest of this module.
@Module({
  imports: [CoreModule, SharedModule],
  controllers: [
    FakeCadTrustController,
    FakeJcmController,
    FakeNdcGhgController,
    FakeKycController,
    FakeMrvGatewayController,
    FakeDanController,
    FakeKhurController,
  ],
})
export class FakeExternalModule {}
