<?xml version="1.0" encoding="UTF-8"?>
<!--
  edirom.mei2metsmods.xsl
  =======================
  Converts an Edirom "source" MEI file (facsimile <surface>/<zone> data
  linked via <measure facs="#zone">) into a METS/MODS document.

  MEI Garage variant: this stylesheet is invoked by mei-xsl-converter's
  MEIXSLConverter, which only ever calls applyTemplates() on the uploaded
  document without setting any stylesheet parameters and without a
  checkout of the edition repository. Consequently:
    - the cross-file lookup of the linked "work" MEI (for composer/work
      title) will simply not resolve here and is silently omitted
    - all xsl:param defaults below are effectively fixed constants in
      this deployment; institution-specific info (rights, owner, the
      published URL of the score file) is therefore left blank/omitted
      rather than defaulting to a guessed value, and should be filled in
      by post-processing if needed

  Mapping:
    meiHead/manifestationList/manifestation   -> mods:mods (dmdSec DMDLOG_0000)
    music/facsimile/surface                   -> fileSec file groups +
                                                  structMap TYPE="PHYSICAL" (one page div per surface)
    surface/zone[@type='measure']             -> structMap TYPE="MUSICAL" <area> COORDS
    body//measure/@facs (-> zone -> surface)   -> links each measure to its page image
    measure/@xml:id                           -> IDREF into the SCORE file (the MEI file itself)

  See xslt/ediromMei2metsmods.xsl in Edirom/EditionExample for the
  full-featured version (with work-file lookup and configurable params)
  used for local/batch conversion outside of MEI Garage.
-->
<xsl:stylesheet version="3.0"
   xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
   xmlns:mets="http://www.loc.gov/METS/"
   xmlns:mods="http://www.loc.gov/mods/v3"
   xmlns:xlink="http://www.w3.org/1999/xlink"
   xmlns:ed="http://www.edirom.de/"
   xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
   xmlns:xs="http://www.w3.org/2001/XMLSchema"
   xpath-default-namespace="http://www.music-encoding.org/ns/mei"
   exclude-result-prefixes="xs">

   <xsl:output method="xml" indent="yes" encoding="UTF-8"/>

   <!-- ================= parameters (never overridden by MEIGarage; see header) ================= -->
   <xsl:param name="score-file-url" as="xs:string" select="''"/>
   <xsl:param name="image-suffix-default" as="xs:string" select="'/full/full/0/default.jpg'"/>
   <xsl:param name="image-suffix-max" as="xs:string" select="'/full/max/0/default.jpg'"/>
   <xsl:param name="image-suffix-thumb" as="xs:string" select="'/full/200,/0/default.jpg'"/>
   <xsl:param name="extent-unit" as="xs:string" select="'Bl.'"/>
   <xsl:param name="owner-name" as="xs:string" select="''"/>
   <xsl:param name="owner-site-url" as="xs:string" select="''"/>
   <xsl:param name="owner-contact" as="xs:string" select="''"/>
   <xsl:param name="owner-logo" as="xs:string" select="''"/>
   <xsl:param name="rights-statement" as="xs:string" select="''"/>
   <xsl:param name="rights-url" as="xs:string" select="''"/>

   <xsl:template match="/">
      <xsl:variable name="manifestation" select="(//manifestationList/manifestation)[1]"/>
      <xsl:variable name="sourceTitle" select="(//fileDesc/titleStmt/title)[1]"/>
      <xsl:variable name="manifTitle" select="$manifestation/titleStmt/title[1]"/>
      <xsl:variable name="siglum" select="$manifestation/identifier[@type = 'siglum'][1]"/>
      <xsl:variable name="shelfIdent" select="$manifestation/identifier[not(@type = 'siglum')][1]"/>
      <xsl:variable name="sourceType" as="xs:string"
         select="if (matches($siglum, '^Ms')) then 'manuscript'
                 else if (matches($siglum, '^(Pr|Dr)')) then 'print'
                 else 'other'"/>

      <xsl:variable name="surfaces" select="//surface"/>
      <xsl:variable name="pieceLabel" as="xs:string" select="normalize-space($sourceTitle)"/>

      <mets:mets xsi:schemaLocation="http://www.loc.gov/mods/v3 http://www.loc.gov/standards/mods/mods.xsd http://www.loc.gov/METS/ http://www.loc.gov/standards/mets/mets.xsd">

         <mets:metsHdr CREATEDATE="{current-dateTime()}">
            <mets:agent OTHERTYPE="SOFTWARE" ROLE="CREATOR" TYPE="OTHER">
               <mets:name>Edirom edirom.mei2metsmods.xsl</mets:name>
            </mets:agent>
         </mets:metsHdr>

         <mets:dmdSec ID="DMDLOG_0000">
            <mets:mdWrap MDTYPE="MODS">
               <mets:xmlData>
                  <mods:mods>
                     <mods:titleInfo>
                        <mods:title><xsl:value-of select="$sourceTitle"/></mods:title>
                     </mods:titleInfo>

                     <mods:relatedItem type="original">
                        <mods:physicalDescription>
                           <mods:extent><xsl:value-of select="concat(count($surfaces), ' ', $extent-unit)"/></mods:extent>
                        </mods:physicalDescription>
                        <xsl:if test="$shelfIdent">
                           <mods:location>
                              <mods:physicalLocation authority="rism"><xsl:value-of select="$shelfIdent/@type"/></mods:physicalLocation>
                              <mods:shelfLocator><xsl:value-of select="$shelfIdent"/></mods:shelfLocator>
                           </mods:location>
                        </xsl:if>
                     </mods:relatedItem>

                     <xsl:if test="$siglum">
                        <mods:identifier type="siglum"><xsl:value-of select="$siglum"/></mods:identifier>
                     </xsl:if>

                     <xsl:if test="$rights-statement != ''">
                        <mods:accessCondition type="use and reproduction" xlink:href="{$rights-url}"><xsl:value-of select="$rights-statement"/></mods:accessCondition>
                     </xsl:if>
                  </mods:mods>
               </mets:xmlData>
            </mets:mdWrap>
         </mets:dmdSec>

         <xsl:if test="$owner-name != ''">
            <mets:amdSec ID="AMD">
               <mets:rightsMD ID="RIGHTS">
                  <mets:mdWrap MDTYPE="OTHER" MIMETYPE="text/xml" OTHERMDTYPE="EDRIGHTS">
                     <mets:xmlData>
                        <ed:rights>
                           <ed:owner><xsl:value-of select="$owner-name"/></ed:owner>
                           <xsl:if test="$owner-logo != ''">
                              <ed:ownerLogo><xsl:value-of select="$owner-logo"/></ed:ownerLogo>
                           </xsl:if>
                           <xsl:if test="$owner-site-url != ''">
                              <ed:ownerSiteURL><xsl:value-of select="$owner-site-url"/></ed:ownerSiteURL>
                           </xsl:if>
                           <xsl:if test="$owner-contact != ''">
                              <ed:ownerContact><xsl:value-of select="$owner-contact"/></ed:ownerContact>
                           </xsl:if>
                        </ed:rights>
                     </mets:xmlData>
                  </mets:mdWrap>
               </mets:rightsMD>
            </mets:amdSec>
         </xsl:if>

         <mets:fileSec>
            <mets:fileGrp USE="DEFAULT">
               <xsl:for-each select="$surfaces">
                  <mets:file ID="{concat('FILE_', format-number(position(), '0000'), '_DEFAULT')}" MIMETYPE="image/jpeg">
                     <mets:FLocat LOCTYPE="URL" xlink:href="{concat(graphic[1]/@target, $image-suffix-default)}"/>
                  </mets:file>
               </xsl:for-each>
            </mets:fileGrp>
            <mets:fileGrp USE="MAX">
               <xsl:for-each select="$surfaces">
                  <mets:file ID="{concat('FILE_', format-number(position(), '0000'), '_MAX')}" MIMETYPE="image/jpeg">
                     <mets:FLocat LOCTYPE="URL" xlink:href="{concat(graphic[1]/@target, $image-suffix-max)}"/>
                  </mets:file>
               </xsl:for-each>
            </mets:fileGrp>
            <mets:fileGrp USE="THUMBS">
               <xsl:for-each select="$surfaces">
                  <mets:file ID="{concat('FILE_', format-number(position(), '0000'), '_THUMBS')}" MIMETYPE="image/jpeg">
                     <mets:FLocat LOCTYPE="URL" xlink:href="{concat(graphic[1]/@target, $image-suffix-thumb)}"/>
                  </mets:file>
               </xsl:for-each>
            </mets:fileGrp>
            <mets:fileGrp USE="SCORE">
               <mets:file ID="FILE_0001_SCORE" MIMETYPE="application/mei+xml">
                  <mets:FLocat LOCTYPE="URL" xlink:href="{$score-file-url}"/>
               </mets:file>
            </mets:fileGrp>
         </mets:fileSec>

         <mets:structMap TYPE="LOGICAL">
            <mets:div ID="LOG_0000" DMDID="DMDLOG_0000" TYPE="{$sourceType}"
                      LABEL="{normalize-space(string-join(($sourceTitle, $manifTitle), ' - '))}"/>
         </mets:structMap>

         <mets:structMap TYPE="PHYSICAL">
            <mets:div ID="PHYS_0000" TYPE="physSequence">
               <xsl:for-each select="$surfaces">
                  <xsl:variable name="pos" select="position()"/>
                  <xsl:variable name="pos4" select="format-number($pos, '0000')"/>
                  <mets:div ID="{concat('PHYS_', $pos4)}" ORDER="{$pos}" ORDERLABEL="{(@label, @n, string($pos))[1]}" TYPE="page">
                     <mets:fptr FILEID="{concat('FILE_', $pos4, '_DEFAULT')}"/>
                     <mets:fptr FILEID="{concat('FILE_', $pos4, '_MAX')}"/>
                     <mets:fptr FILEID="{concat('FILE_', $pos4, '_THUMBS')}"/>
                  </mets:div>
               </xsl:for-each>
            </mets:div>
         </mets:structMap>

         <mets:structMap TYPE="MUSICAL">
            <mets:div ID="MUS_0000" TYPE="measures">
               <xsl:for-each select="//body//measure[@facs]">
                  <xsl:variable name="mPos" select="position()"/>
                  <xsl:variable name="zoneId" select="substring-after(@facs, '#')"/>
                  <xsl:variable name="zone" select="//zone[@xml:id = $zoneId]"/>
                  <xsl:variable name="surface" select="$zone/ancestor::surface[1]"/>
                  <xsl:variable name="surfacePos" select="if ($surface) then count($surface/preceding::surface) + 1 else ()"/>
                  <mets:div ID="{concat('MUS_0000_', format-number($mPos, '0000'))}" ORDER="{$mPos}"
                            ORDERLABEL="{(@n, @label, string($mPos))[1]}" LABEL="{$pieceLabel}" TYPE="measure">
                     <xsl:if test="$zone and $surfacePos">
                        <mets:fptr>
                           <mets:area SHAPE="RECT"
                                      COORDS="{concat($zone/@ulx, ',', $zone/@uly, ',', $zone/@lrx, ',', $zone/@lry)}"
                                      FILEID="{concat('FILE_', format-number($surfacePos, '0000'), '_DEFAULT')}"/>
                        </mets:fptr>
                     </xsl:if>
                     <mets:fptr>
                        <mets:area FILEID="FILE_0001_SCORE" BEGIN="{@xml:id}" END="{@xml:id}" BETYPE="IDREF"/>
                     </mets:fptr>
                  </mets:div>
               </xsl:for-each>
            </mets:div>
         </mets:structMap>

      </mets:mets>
   </xsl:template>

</xsl:stylesheet>
