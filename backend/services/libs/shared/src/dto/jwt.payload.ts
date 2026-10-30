import { Role } from "../casl/role.enum"
import { CompanyRole } from "../enum/company.role.enum"
import { Designation } from "../enum/designation.enum"

export class JWTPayload {
    constructor(
        public cn: string,
        public n: string,
        public sub: number,
        public r: Role,
        public cid: number,
        public cr: CompanyRole,
        public s: number,
        public dsg?: Designation
    ) {

    }
}