import { JwtAuthGuard } from "@app/shared/auth/guards/jwt-auth.guard";
import { CaService } from "@app/shared/ca/ca.service";
import { CaHeadroomUpdateDto } from "@app/shared/dto/ca.headroom.update.dto";
import { Body, Controller, Post, Request, UseGuards } from "@nestjs/common";
import { ApiBearerAuth } from "@nestjs/swagger";

// Mongolia NCR demo: Corresponding Adjustment (CA) module — see PLAN.md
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
}
