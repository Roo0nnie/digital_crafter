import { oc } from "@orpc/contract"

import { healthContract } from "./health/health.contract.js"
import { meContract } from "./me/me.contract.js"
import { mobileContract } from "./mobile/mobile.contract.js"
import { rbacContract } from "./rbac/rbac.contract.js"

/**
 * V1 contract router (versioned paths, e.g. /v1/health)
 * Assembles all v1 feature contracts and applies the /v1 prefix
 */
export const v1Contract = oc.prefix("/v1").router(
	oc.router({
		health: healthContract,
		me: meContract,
		mobile: mobileContract,
		rbac: rbacContract,
	})
)

export type V1Contract = typeof v1Contract
