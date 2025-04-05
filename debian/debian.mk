################################################################################
#
# debian
#
################################################################################

define DEBIAN_BUILD_CMDS
	./debian/bootstrap.sh \
		$(BR2_ARCH) \
		$(BR2_DEBIAN_RELEASE) \
		$(BR2_DEBIAN_SIZE) \
		$(BR2_DEBIAN_COMPONENTS) \
		$(BR2_DEBIAN_PACKAGES) \
		$(BR2_TARGET_GENERIC_HOSTNAME) \
		$(BR2_DEBIAN_USERNAME) \
		$(BR2_DEBIAN_PASSWORD) \
		$(BR2_DEBIAN_LOCALE) \
		$(BR2_DEBIAN_TIMEZONE) \
		$(BINARIES_DIR)
endef

$(eval $(generic-package))
