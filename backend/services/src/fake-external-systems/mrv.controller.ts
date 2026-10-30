import { Body, Controller, Post, Query } from "@nestjs/common";
import * as crypto from "crypto";

// Mongolia NCR demo Phase 4.5: fake "One-Way Cryptographic MRV Ingestion
// Gateway" responder (report §7.1, ADB National MRV Framework Output) —
// stands in for the HSM-signed inbound data feed from ADB's MRV
// framework. A simple HMAC (not a real HSM) is enough to demo the
// verify/reject round trip; /sign exists only so this demo has a way to
// produce a valid signature to submit, since the real ADB-side signer
// doesn't exist yet.
const FAKE_HSM_SECRET = "mongolia-ncr-demo-fake-hsm-key";
let failureMode = false;

function computeSignature(payload: string): string {
  return crypto
    .createHmac("sha256", FAKE_HSM_SECRET)
    .update(payload)
    .digest("hex");
}

@Controller("mrv")
export class FakeMrvGatewayController {
  @Post("sign")
  sign(@Body() body: { payload: string }) {
    return { signature: computeSignature(body.payload) };
  }

  @Post("verify")
  verify(@Body() body: { payload: string; signature: string }) {
    if (failureMode) {
      return { verified: false, reason: "Simulated signature mismatch" };
    }
    const expected = computeSignature(body.payload);
    return { verified: expected === body.signature };
  }

  @Post("_admin/toggle-failure")
  toggleFailure(@Query("fail") fail: string) {
    failureMode = fail === "true";
    return { failureMode };
  }
}
