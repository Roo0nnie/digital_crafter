import { Controller } from "@nestjs/common"
import { Implement } from "@orpc/nest"
import { implement } from "@orpc/server"
import { AllowAnonymous } from "@thallesp/nestjs-better-auth"

import { v1 } from "@/config/api-versions.config"

import { MobileService } from "./mobile.service"

@Controller()
export class MobileController {
	constructor(private readonly service: MobileService) {}

	@AllowAnonymous()
	@Implement(v1.mobile.versionPolicy)
	async versionPolicy() {
		return implement(v1.mobile.versionPolicy).handler(async () => {
			return this.service.versionPolicy()
		})
	}
}
