import { BankOutlined } from '@ant-design/icons';
import { Col, Card, Skeleton, Row } from 'antd';
import './companyDetailsComponent.scss';
import { addCommSep } from '../../../Definitions/Definitions/programme.definitions';
import { CarbonSystemType } from '../../../Definitions/Enums/carbonSystemType.enum';
import { CompanyRole } from '../../../Definitions/Enums/company.role.enum';
import { GovDepartment } from '../../../Definitions/Enums/govDep.enum';
import { SectoralScope } from '../../../Definitions/Enums/sectoralScope.enum';
import CompanyRoleIcon from '../../IconComponents/CompanyRoleIcon/companyRoleIcon';

// Registration document fields are meant to hold uploaded-file URLs only
// (see UserService.create, which rejects non-base64 values for these
// fields at registration time) — this guard is defense-in-depth against
// rendering an unexpected scheme (e.g. `javascript:`) as a clickable link.
const isSafeDocumentUrl = (url: any): boolean =>
  typeof url === 'string' && /^https?:\/\//i.test(url);

export const CompanyDetailsComponent = (props: any) => {
  const { t, companyDetails, userDetails, isLoading, regionField, systemType } = props;

  const getEnumKeysFromValues = (values: string[]): string[] => {
    const enumKeys: string[] = [];
    for (const key in SectoralScope) {
      if (values.includes(SectoralScope[key as keyof typeof SectoralScope])) {
        enumKeys.push(key);
      }
    }

    return enumKeys;
  };

  return (
    <Card className="card-container">
      <div className="info-view">
        <div className="title">
          <span className="title-icon">
            <BankOutlined />
          </span>
          <span className="title-text">{t('companyDetails:organisationDetailsHeading')}</span>
        </div>
        <Skeleton loading={isLoading} active>
          <Row className="field">
            <Col span={12} className="field-key">
              {t('companyDetails:name')}
            </Col>
            <Col span={12} className="field-value">
              {companyDetails.name ? companyDetails.name : '-'}
            </Col>
          </Row>
          {(companyDetails?.companyRole === CompanyRole.GOVERNMENT ||
            companyDetails?.companyRole === CompanyRole.MINISTRY) && (
            <>
              <Row className="field">
                <Col span={12} className="field-key">
                  {t('companyDetails:ministry')}
                </Col>
                <Col span={12} className="field-value">
                  {companyDetails.ministry ? companyDetails.ministry : '-'}
                </Col>
              </Row>
              <Row className="field">
                <Col span={12} className="field-key">
                  {t('companyDetails:govDep')}
                </Col>
                <Col span={12} className="field-value">
                  {companyDetails?.govDep
                    ? Object.keys(GovDepartment)[
                        Object.values(GovDepartment).indexOf(
                          companyDetails?.govDep as GovDepartment
                        )
                      ]
                    : '-'}
                </Col>
              </Row>
            </>
          )}
          <Row className="field">
            <Col span={12} className="field-key">
              {t('companyDetails:taxId')}
            </Col>
            <Col span={12} className="field-value nextline-overflow">
              {companyDetails.taxId && companyDetails?.companyRole !== CompanyRole.GOVERNMENT
                ? companyDetails.taxId
                : '-'}
            </Col>
          </Row>
          <Row className="field">
            <Col span={12} className="field-key">
              {t('companyDetails:paymentId')}
            </Col>
            <Col span={12} className="field-value nextline-overflow">
              {companyDetails.paymentId ? companyDetails.paymentId : '-'}
            </Col>
          </Row>
          <Row className="field">
            <Col span={12} className="field-key">
              {t('companyDetails:companyRole')}
            </Col>
            <Col span={12} className="field-value">
              <CompanyRoleIcon t={t} role={companyDetails.companyRole} />
            </Col>
          </Row>
          {companyDetails?.companyRole === CompanyRole.MINISTRY && (
            <>
              <Row className="field">
                <Col span={12} className="field-key">
                  {t('companyDetails:ministerName')}
                </Col>
                <Col span={12} className="field-value">
                  {companyDetails.nameOfMinister ? companyDetails.nameOfMinister : '-'}
                </Col>
              </Row>
              <Row className="field">
                <Col span={12} className="field-key">
                  {t('companyDetails:sectoralScope')}
                </Col>
                <Col span={12} className="field-value">
                  {companyDetails.sectoralScope
                    ? getEnumKeysFromValues(companyDetails.sectoralScope).join(', ')
                    : '-'}
                </Col>
              </Row>
            </>
          )}
          <Row className="field">
            <Col span={12} className="field-key">
              {t('companyDetails:email')}
            </Col>
            <Col span={12} className="field-value nextline-overflow">
              {companyDetails.email ? companyDetails.email : '-'}
            </Col>
          </Row>
          <Row className="field">
            <Col span={12} className="field-key">
              {t('companyDetails:phoneNo')}
            </Col>
            <Col span={12} className="field-value">
              {companyDetails.phoneNo ? companyDetails.phoneNo : '-'}
            </Col>
          </Row>
          <Row className="field">
            <Col span={12} className="field-key">
              {t('companyDetails:faxNo')}
            </Col>
            <Col span={12} className="field-value">
              {companyDetails.faxNo ? companyDetails.faxNo : '-'}
            </Col>
          </Row>
          <Row className="field">
            <Col span={12} className="field-key">
              {t('companyDetails:website')}
            </Col>
            <Col span={12} className="field-value ellipsis-overflow">
              {companyDetails.website ? (
                <a target={'blank'} href={companyDetails.website}>
                  {companyDetails.website}
                </a>
              ) : (
                '-'
              )}
            </Col>
          </Row>
          <Row className="field">
            <Col span={12} className="field-key">
              {t('companyDetails:address')}
            </Col>
            <Col span={12} className="field-value">
              {companyDetails.address ? companyDetails.address : '-'}
            </Col>
          </Row>
          {companyDetails.beneficialOwnerInfo && (
            <Row className="field">
              <Col span={12} className="field-key">
                {t('companyDetails:beneficialOwnerInfo')}
              </Col>
              <Col span={12} className="field-value">
                {companyDetails.beneficialOwnerInfo}
              </Col>
            </Row>
          )}
          {(companyDetails.stateRegistrationCertificate ||
            companyDetails.charterDocument ||
            companyDetails.authorizedRepresentativeDecision) && (
            <Row className="field">
              <Col span={12} className="field-key">
                {t('companyDetails:registrationDocuments')}
              </Col>
              <Col span={12} className="field-value">
                {companyDetails.stateRegistrationCertificate && (
                  <div>
                    {isSafeDocumentUrl(companyDetails.stateRegistrationCertificate) ? (
                      <a
                        href={companyDetails.stateRegistrationCertificate}
                        target="_blank"
                        rel="noreferrer"
                      >
                        {t('companyDetails:stateRegistrationCertificate')}
                      </a>
                    ) : (
                      t('companyDetails:stateRegistrationCertificate')
                    )}
                  </div>
                )}
                {companyDetails.charterDocument && (
                  <div>
                    {isSafeDocumentUrl(companyDetails.charterDocument) ? (
                      <a href={companyDetails.charterDocument} target="_blank" rel="noreferrer">
                        {t('companyDetails:charterDocument')}
                      </a>
                    ) : (
                      t('companyDetails:charterDocument')
                    )}
                  </div>
                )}
                {companyDetails.authorizedRepresentativeDecision && (
                  <div>
                    {isSafeDocumentUrl(companyDetails.authorizedRepresentativeDecision) ? (
                      <a
                        href={companyDetails.authorizedRepresentativeDecision}
                        target="_blank"
                        rel="noreferrer"
                      >
                        {t('companyDetails:authorizedRepresentativeDecision')}
                      </a>
                    ) : (
                      t('companyDetails:authorizedRepresentativeDecision')
                    )}
                  </div>
                )}
              </Col>
            </Row>
          )}
          {regionField && (
            <Row className="field">
              <Col span={12} className="field-key">
                {t('companyDetails:province')}
              </Col>
              <Col span={12} className="field-value">
                {companyDetails.provinces ? companyDetails.provinces.join(', ') : '-'}
              </Col>
            </Row>
          )}
          {![
            CompanyRole.CERTIFIER,
            CompanyRole.CLIMATE_FUND,
            CompanyRole.EXECUTIVE_COMMITTEE,
          ].includes(companyDetails?.companyRole) && (
            <Row className="field">
              <Col span={12} className="field-key">
                {t('companyDetails:programmeCount')}
              </Col>
              <Col span={12} className="field-value">
                {companyDetails.programmeCount ? companyDetails.programmeCount : '-'}
              </Col>
            </Row>
          )}

          {![
            CompanyRole.CERTIFIER,
            CompanyRole.CLIMATE_FUND,
            CompanyRole.EXECUTIVE_COMMITTEE,
          ].includes(companyDetails?.companyRole) && (
            <Row className="field">
              <Col span={12} className="field-key">
                {t('companyDetails:creditBalance')}
              </Col>
              <Col span={12} className="field-value">
                {companyDetails.creditBalance ? addCommSep(companyDetails.creditBalance) : '-'}
              </Col>
            </Row>
          )}

          {companyDetails?.companyRole === CompanyRole.PROGRAMME_DEVELOPER && (
            <>
              <Row className="field">
                <Col span={12} className="field-key">
                  {t('companyDetails:track1CreditBalance')}
                </Col>
                <Col span={12} className="field-value">
                  {companyDetails.slcfAccountBalance?.TRACK_1
                    ? addCommSep(companyDetails.slcfAccountBalance?.TRACK_1)
                    : '-'}
                </Col>
              </Row>
              <Row className="field">
                <Col span={12} className="field-key">
                  {t('companyDetails:track2CreditBalance')}
                </Col>
                <Col span={12} className="field-value">
                  {companyDetails.slcfAccountBalance?.TRACK_2
                    ? addCommSep(companyDetails.slcfAccountBalance?.TRACK_2)
                    : '-'}
                </Col>
              </Row>
              <Row className="field">
                <Col span={12} className="field-key">
                  {t('companyDetails:totalRetiredCredits')}
                </Col>
                <Col span={12} className="field-value">
                  {companyDetails.secondaryAccountBalance?.local?.total
                    ? addCommSep(companyDetails.secondaryAccountBalance?.local?.total)
                    : '-'}
                </Col>
              </Row>
            </>
          )}

          {parseInt(companyDetails.state) === 0 ? (
            <Row className="field">
              <Col span={12} className="field-key">
                {t('companyDetails:remarks')}
              </Col>
              <Col span={12} className="field-value">
                {companyDetails.remarks ? companyDetails.remarks : '-'}
              </Col>
            </Row>
          ) : (
            ''
          )}
          {companyDetails?.companyRole === CompanyRole.GOVERNMENT &&
            systemType !== CarbonSystemType.MRV && (
              <>
                <Row className="field">
                  <Col span={12} className="field-key">
                    {t('companyDetails:omgePercentage')}
                  </Col>
                  <Col span={12} className="field-value">
                    {companyDetails.omgePercentage ? companyDetails.omgePercentage : '-'}
                  </Col>
                </Row>
              </>
            )}
          {companyDetails?.companyRole === CompanyRole.GOVERNMENT && (
            <>
              <Row className="field">
                <Col span={12} className="field-key">
                  {t('companyDetails:nationalSopValue')}
                </Col>
                <Col span={12} className="field-value">
                  {companyDetails.nationalSopValue ? companyDetails.nationalSopValue : '-'}
                </Col>
              </Row>
            </>
          )}
        </Skeleton>
      </div>
    </Card>
  );
};
