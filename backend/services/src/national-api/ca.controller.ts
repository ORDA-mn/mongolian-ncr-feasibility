import { JwtAuthGuard } from "@app/shared/auth/guards/jwt-auth.guard";
import { CaService } from "@app/shared/ca/ca.service";
import { CaHeadroomUpdateDto } from "@app/shared/dto/ca.headroom.update.dto";
import {
  Body,
  Controller,
  Param,
  Post,
  Request,
  UseGuards,
} from "@nestjs/common";
import { ApiBearerAuth } from "@nestjs/swagger";

// Mongolia NCR demo: Corresponding Adjustment (CA) module — see docs/DEVELOPMENT_LOG.md
// Phase 2. Read endpoints reconcile pending CA entries against their
// Tier 4 approval gate (see CaService) before returning, so the register/
// headroom always reflect the latest sign-off state.
@Controller("ca")
export class CaController {
  constructor(private readonly caService: CaService) {}

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("register")
  async register() {
    return this.caService.listRegister();
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("headroom")
  async headroom() {
    return this.caService.getHeadroom();
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("headroom/update")
  async updateHeadroom(@Body() dto: CaHeadroomUpdateDto, @Request() req) {
    return this.caService.updateHeadroom(
      req.user,
      dto.ndcTargetTco2e,
      dto.domesticReserveRingFenceTco2e
    );
  }

  // Phase 4.3: syncs the NDC target/ring-fence configuration from the
  // fake NDC tracking system, alongside the existing manual editor above.
  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("headroom/syncFromNdcTracking")
  async syncFromNdcTracking(@Request() req) {
    return this.caService.syncFromNdcTracking(req.user);
  }

  // Phase 4.1: retries the CAD Trust sync for a CONFIRMED entry whose
  // last sync attempt was FAILED — demos the report's own documented open
  // risk (Section 9.4.1: no fallback procedure defined for a CAD Trust
  // sync failure) with a real recovery action.
  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("register/:caEventId/retryCadTrustSync")
  async retryCadTrustSync(@Param("caEventId") caEventId: string) {
    return this.caService.retryCadTrustSync(caEventId);
  }
}
