######################################
# docker-openresearch-stack          #
######################################

ARG BASE_IMAGE_TAG=1.39.17-php8.2-20261120T2246
ARG OPENRESEARCH_STACK_VERSION=1.39.17-006

FROM gesinn/mediawiki:${BASE_IMAGE_TAG}

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

### No Composer cache in the image: www-data has no writable home directory
### and a cache would only bloat the image (avoids "Cannot create cache directory")
ENV COMPOSER_CACHE_DIR=/dev/null

# start from scratch
#RUN rm -rf LocalSettings.php /var/www/data

# install required packages
# hadolint ignore=DL3008,DL3015,DL4006
RUN \
	### install required apt packages
	#
	# (cron 6))
	# ghostscript 1)
	# gnupg 3)
	# imagemagick 1)
	# libpng-dev 4)
	# libzip-dev 5)
	# poppler-utils 1)
	# software-properties-common 3)
	# wget 3)
	# zip 5)
	# zlib1g-dev 4)
	# libldap2-dev 8)
	#
	# 1) PDFHandler
	# 3) External_Data PlantUML
	# 4) php-gd / QRLite (PNG)
	# 5) SemanticResultFormats (phpoffice/phpspreadsheet)
	# (6) running jobs)
	# 7) caching
	# 8) LDAP
	apt-get update && \
	apt-get install -y --no-install-recommends ghostscript gnupg imagemagick libpng-dev libzip-dev poppler-utils wget zip zlib1g-dev libldap2-dev && \
	rm -rf /var/lib/apt/lists/* && \
	#
	#
	### install required php packages
	#
	# gd 1)
	# zip 2)
	#
	# 1) QRLite (PNG)
	# 2) SemanticResultFormats (phpoffice/phpspreadsheet)
	docker-php-ext-install gd zip && \
    #
	### Set permissions (set to 1777 by default at https://github.com/docker-library/php/commit/3dc959846f1d44d6c3200f657dee762885847a2c)
	# Required to support symlink the long path to short path "wiki-xxx -> ."
	chmod 755 /var/www/html && \
	#
	### Add build tools and patches folder
	curl -LJ https://github.com/gesinn-it-pub/docker-mediawiki-tools/archive/refs/tags/5.5.0.tar.gz | tar xzC / --strip-components 1

# override by custom tools
COPY tools /tools
RUN chmod +x /build-tools/* /tools/*
ENV PATH="/tools:/build-tools:${PATH}"

### apply MediaWiki patches
COPY patches /patches

### add php-settings (production)
### and Apache hardening (deny by default, see apache/zz-hardening.conf).
### mod_remoteip is loaded but inactive until TRUSTED_PROXIES is set at runtime
### (see tools/configure-trusted-proxies.sh).
### The access log carries the duration of the request (%D, microseconds), see apache/zz-access-log.conf.
COPY php-settings /usr/local/etc/php/conf.d
COPY apache/zz-hardening.conf /etc/apache2/conf-available/zz-hardening.conf
COPY apache/zz-access-log.conf /etc/apache2/conf-available/zz-access-log.conf
RUN cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/conf.d/10-php.ini" && \
	chmod 644 /usr/local/etc/php/conf.d/* && \
	a2enconf zz-hardening zz-access-log && \
	a2enmod remoteip

### We need to change owner here to allow sync with work volume and vagrant user (being member of www-data group)
RUN chown -R www-data:www-data \
	/var/www/html/vendor \
	/var/www/html/composer.lock \
	/var/www/html/composer.local.json

######################################
# install Java                       #
#
# - External_Data PlantUML
######################################
# hadolint ignore=DL3008,DL3015,DL3047,DL4001,DL4006
RUN mkdir -p /etc/apt/keyrings && \
	wget -O - https://packages.adoptium.net/artifactory/api/gpg/key/public | tee /etc/apt/keyrings/adoptium.asc && \
	echo "deb [signed-by=/etc/apt/keyrings/adoptium.asc] https://packages.adoptium.net/artifactory/deb $(awk -F= '/^VERSION_CODENAME/{print$2}' /etc/os-release) main" | tee /etc/apt/sources.list.d/adoptium.list && \
	apt-get update && \
	apt-get install -y --no-install-recommends temurin-11-jre && \
	rm -rf /var/lib/apt/lists/*


######################################
# install PlantUML                   #
######################################
# hadolint ignore=DL3003,DL3047,DL4001
RUN wget https://github.com/plantuml/plantuml/releases/download/v1.2022.14/plantuml-1.2022.14.jar -P /usr/share/java && \
    (cd /usr/share/java && ln -snf plantuml-1.2022.14.jar plantuml.jar)

# hadolint ignore=DL3066
USER www-data

RUN \
    ### Chameleon
    composer-require.sh mediawiki/chameleon-skin 5.0.3 && \
    #
    #
    ### AdminLinks
    get-github-extension.sh AdminLinks 0.6.3 && \
    #
    #
    ### ApprovedRevs (2.1.2 is the last version that supports MW 1.39)
    get-github-extension.sh ApprovedRevs 2.1.2 && \
    #
    #
    ### Arrays (2.2.2)
    get-github-extension.sh Arrays 2.2.2 gesinn-it-pub/mediawiki-extensions-Arrays && \
    #
    #
    ### AutoCreatePage (2024-11-02)
    get-github-extension.sh AutoCreatePage 34541a8e247e434cb7d11d0b27540713d44f0940 mkroetzsch/AutoCreatePage && \
    #
    #
    ### Extension:CategoryTree (TODO: required?)
    #
    #
    ### Extension:WikiEditor
    ### Required by CodeEditor
    #
    #
    ### Extension:CodeEditor
    ### Requires WikiEditor
    #
    #
    ### CirrusSearch (dev-REL1_39)
    # other approaches to install from extension distributor or from source fails
    composer-require.sh mediawiki/cirrussearch dev-REL1_39 && \
    #
    #
    ### CookieWarning (2024-06-17)
    get-github-extension.sh CookieWarning 12ae098983daf939f0eaac55e6992184f6e5d7e9 && \
    #
    #
    ### ConfirmAccount (REL1_39 2025-12-15)
    get-github-extension.sh ConfirmAccount 15e760d82b4db84f52e2afd2193098aff5155fda && \
    #
    #
    ### ConfirmEdit (enabled as shipped with MediaWiki)
    #
    #
    ### CSS (2022-02-06)
    get-github-extension.sh CSS 91f9d53fc0c58e2772719cf5e9d0bfd3d12151d4 && \
    #
    #
    ### DateDiff (2024-06-11)
    get-github-extension.sh DateDiff a059492b1616c312326a64e47e1766837561d77e && \
    #
    #
    ### DisplayTitle (2026-10-25)
    get-github-extension.sh DisplayTitle 4.2.2 gesinn-it-pub/mediawiki-extensions-DisplayTitle && \
    #
    #
    ### Echo (REL1_39 2024-05-13)
    get-github-extension.sh Echo 1ca913d35f0540813cb646b622c47fcaadff7af9 && \
    #
    #
    ### EditAccount (2026-11-17)
    get-github-extension.sh EditAccount 3.1.2 gesinn-it-pub/EditAccount && \
    #
    #
    ### Elastica
    get-extension.sh Elastica https://github.com/gesinn-it/extdist.wmflabs.org/raw/main/dist/extensions/Elastica-REL1_39-426e234.tar.gz && \
    COMPOSER=composer.local.json composer config --json --merge extra.merge-plugin.include '["extensions/Elastica/composer.json"]' && \
    #
    #
    ### ExternalData
    get-github-extension.sh ExternalData 3.4 && \
    #
    #
    ### IDProvider
    get-github-extension.sh IDProvider 3.0.2 gesinn-it/IDProvider && \
    #
    #
    #### ImageMap (enabled as shipped with MediaWiki)
    #
    #
    ### JSBreadCrumbs
    # 8ccb1bd54130392add7e0b04399c1fc8ddf57a68 is the last commit of the upstream REL1_39 branch
    # (deleted upstream, archived as tag REL1_39 on 2026-06-12) -> last commit compatible with MW 1.39.
    # Upstream version tags (1.1.0/1.1.1/1.1.2) are not reliably maintained/in sync with REL branches,
    # so pin the commit id directly instead of a version tag. Verified 2026-08-14.
    get-github-extension.sh JSBreadCrumbs 8ccb1bd54130392add7e0b04399c1fc8ddf57a68 && \
    #
    #
    ### LegalLogin (2024-05-18)
    get-github-extension.sh LegalLogin 88cbd83b53501a7f123e22cd81b6f1fd583a22ac && \
    #
    #
    ### Loops (REL1_39 2024-11-25)
    get-github-extension.sh Loops 83cd81d53ad49d1d46050203d74836f6d3534fea && \
    #
    #
    ### Maps
    composer-require.sh mediawiki/maps 11.0.1 && \
    #
    #
    ### Matomo
    get-github-extension.sh Matomo v5.0.0 DaSchTour/matomo-mediawiki-extension && \
    #
    #
    ### Mermaid
    composer-require.sh mediawiki/mermaid 6.0.2 && \
    #
    #
    ### Modern Timeline (2025-07-07)
    composer-require.sh professional-wiki/modern-timeline 2.0.0 && \
    #
    #
    ### MultimediaViewer (enabled as shipped with MediaWiki)
    #
    #
    ### NativeSvgHandler (2024-06-12)
    get-github-extension.sh NativeSvgHandler 35cec08197a8d4bc76e65e66849d520d55394be9 && \
    #
    #
    ### NumberFormat (2024-05-18)
    get-github-extension.sh NumberFormat 77df860bf8157d468d080c09f06f62199986bbca && \
    #
    #
    ### OpenLayers (2024-05-18)
    get-github-extension.sh OpenLayers cc52c04c68a8e7ee80241edf4de4ec1413bf705e  && \
    #
    #
    ### ParserFunctions enabled as shipped with MediaWiki)
    #
    #
	### PageForms (2026-11-08)
	get-github-extension.sh PageForms 2.5.1 gesinn-it/mediawiki-extensions-PageForms && \
    #
    #
    ### TextExtracts (enabled as shipped with MediaWiki)
    #
    #
    ### PageImages (enabled as shipped with MediaWiki)
    #
    #
    ### Popups (2022-03-06)
    # TODO
    # RUN get-github-extension.sh Popups b6eb2627ff3f1fc93060f663efc2f8b302dbb376
    #
    #
    ### RegexFunctions (2024-06-12)
    get-github-extension.sh RegexFunctions 125ebe751969fda3f1fbc89316bccabaac0655c4 && \
    #
    #
    ### ReplaceText (enabled as shipped with MediaWiki)
    #
    #
    ### SemanticMediaWiki (2025-04-14)
    composer-require.sh mediawiki/semantic-media-wiki 5.1.0 && \
    ## temp. use bccedaf220e81bdf0568423abea387948318d586 for https://github.com/SemanticMediaWiki/SemanticMediaWiki/commit/5941613b5ab0f09043fb0a150433d0784dcb2057
	# get-github-extension.sh SemanticMediaWiki bccedaf220e81bdf0568423abea387948318d586 SemanticMediaWiki/SemanticMediaWiki && \
	# COMPOSER=composer.local.json composer config --json --merge extra.merge-plugin.include '["extensions/SemanticMediaWiki/composer.json"]' && \
	#
    #
    ### SemanticCompoundQueries (2025-09-14)
    composer-require.sh mediawiki/semantic-compound-queries 3.0.0 && \
    #
    #
    ### SemanticDependencyUpdater
    get-github-extension.sh SemanticDependencyUpdater 4.2.0 gesinn-it/SemanticDependencyUpdater && \
    #
    #
    ### SemanticExtraSpecialProperties (2025-03-10)
    composer-require.sh mediawiki/semantic-extra-special-properties 4.0.0 && \
    #
    #
    ### SemanticResultFormats (2026-02-10)
    # temp. use 02628215a3a19a0efb8752156e37b34574f1ebfa for latest graph format that includes graphfieldpages option
    composer-require.sh phpoffice/phpspreadsheet 1.30.5 && \
    composer-require.sh mediawiki/semantic-result-formats 5.2.0 && \
    # get-github-extension.sh SemanticResultFormats be6ad81fa445d5977d5649b64914a98b68e01a22 SemanticMediaWiki/SemanticResultFormats && \
    # COMPOSER=composer.local.json composer config --json --merge extra.merge-plugin.include '["extensions/SemanticResultFormats/composer.json"]' && \
    #
    #
    ### SimpleTooltip
    # TODO
    # RUN get-github-extension.sh SimpleTooltip 2476bff8f4555f86795c26ca5fdb7db99bfe58d1 Fannon/SimpleTooltip
    #
    #
    ### TitleIcon
    get-github-extension.sh TitleIcon 6.1 && \
    #
    #
    ### UrlGetParameters (2024-05-19)
    get-github-extension.sh UrlGetParameters cf2712be11210bdcc6c358ccd59935979e91b732 && \
    #
    #
    ### UserFunctions (2024-05-19)
    get-github-extension.sh UserFunctions 1f98fedf1509a8b497834aac9b5830afa2673a21 && \
    #
    #
    ### UserMerge (2024-03-26)
    # This is the last commit before MW 1.41 is required
    get-github-extension.sh UserMerge 2b76ea5165cec8c686c097799e1dc4f84c9aad71 && \
    #
    #
    ### Variables
    get-github-extension.sh Variables v2.5.3 && \
    #
    #
    ### VEForAll
    #get-github-extension.sh VEForAll 0.5.2 && \
    get-github-extension.sh VEForAll 3a71f9016a1a27cc53a69805ba84025f4574688e && \
    ### (Warning: patch applied to this extension, adding ext.visualEditor.mwgallery)
    patch.sh extensions/VEForAll/extension.json

######################################
# composer update                    #
######################################
# Composer >= 2.9 applies stricter default package checks that reject the pinned
# versions. These versions are required for MediaWiki 1.39 compatibility, so the
# check is disabled for this step only.
RUN COMPOSER_NO_SECURITY_BLOCKING=1 composer-update.sh

######################################
# patches                            #
######################################
# TODO
#RUN \
#    # Autocompletion in search field does not work
#    sed -i "s!ApiBase::LIMIT_SML1!100!g" \
#	    includes/api/Validator/ApiParamValidator.php

### SemanticResultFormats patch
# SRF_Array.php: fix #arrayprint with modern Arrays extension (ExtArrays::VERSION constant removed in Arrays 2.x)
# upstream issue: https://github.com/SemanticMediaWiki/SemanticResultFormats/issues/1057
# hadolint ignore=DL3059
RUN patch.sh extensions/SemanticResultFormats/formats/array/SRF_Array.php

### ExternalData patch
# EDScribunto.php: backport of the CVE-2026-100382 fix (trims Lua argument keys
# before they reach EDConnectorExe, closing a whitespace-based bypass of the
# wiki-wide command configuration); upstream fix requires ExternalData 3.7 /
# MW >= 1.42, this repo is pinned to ExternalData 3.4 (MW 1.39)
# upstream commit: https://github.com/wikimedia/mediawiki-extensions-ExternalData/commit/6ef8b541
# hadolint ignore=DL3059
RUN patch.sh extensions/ExternalData/includes/EDScribunto.php

######################################
# add openresearch-stack settings    #
######################################
COPY --chown=www-data:www-data LocalSettings.Include.php /var/www/html/.
COPY --chown=www-data:www-data LocalSettings.OpenResearchStack /var/www/html/LocalSettings.OpenResearchStack

######################################
# set openresearch-stack version     #
######################################
# hadolint ignore=SC2086
RUN echo $OPENRESEARCH_STACK_VERSION > openresearch-stack-version.txt && \
    echo "\$wgOpenResearchStackVersion = '$OPENRESEARCH_STACK_VERSION';" >> LocalSettings.Include.php

######################################
# add php-settings                   #
######################################
# TODO: needs to be changed
#ADD php-settings /usr/local/etc/php/conf.d
#RUN chmod 644 /usr/local/etc/php/conf.d/*

# use as volume for persistent storage of data, e.g. the current LocalSettings.php
# TODO: do we need this?
# RUN mkdir /data

# hadolint ignore=DL3002,DL3066
USER root
CMD [ "startup-container.sh" ]
