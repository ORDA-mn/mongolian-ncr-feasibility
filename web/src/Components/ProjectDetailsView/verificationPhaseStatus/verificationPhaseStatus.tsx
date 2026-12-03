import { CheckOutlined } from '@ant-design/icons';
import { useTranslation } from 'react-i18next';
import UploadingSVG from '../../../Assets/Images/uploading.svg';
import { ProjectLifecycleStatus } from '../../../Definitions/Enums/programmeStage.enum';
import { getStatusTitle, STATUS_ORDER } from '../postAuthorisationStatus.util';
import './verificationPhaseStatus.scss';

interface IVerificationPhaseStatus {
  programmeDetails: any;
}

const VerificationPhaseStatus = (props: IVerificationPhaseStatus) => {
  const { programmeDetails } = props;
  const { t } = useTranslation(['registry']);

  const projectLifecycleStatus: ProjectLifecycleStatus | undefined =
    programmeDetails?.projectLifecycleStatus;
  const currentIndex = projectLifecycleStatus ? STATUS_ORDER.indexOf(projectLifecycleStatus) : -1;

  return (
    <div className="verification-phase-section">
      <div className="verification-title-section">
        <UploadingSVG className="uploading-icon" />
        <p className="title">{t('registry:postAuthorisation.lifecycleStatus')}</p>
      </div>
      <div className="verification-activities">
        <div className="lifecycle-status-scroll">
          <div className="lifecycle-status-track">
            {STATUS_ORDER.map((status, index) => {
              const isCurrent = index === currentIndex;
              const isDone = !isCurrent && currentIndex >= 0 && index < currentIndex;
              const isFirst = index === 0;
              const isLast = index === STATUS_ORDER.length - 1;
              // Segment to the left of this icon mirrors the previous
              // item's own "done" state (it's the same physical line, so
              // e.g. the line leading into the current step is colored if
              // the step before it was completed); hidden rather than
              // omitted at the ends so both sides stay equal width and the
              // icon stays centered over its title.
              const leftDone = !isFirst && currentIndex >= 0 && index - 1 < currentIndex;

              return (
                <div className="lifecycle-status-item" key={status}>
                  <div className="lifecycle-status-node">
                    <span
                      className={`status-connector${leftDone ? ' status-connector-done' : ''}${
                        isFirst ? ' status-connector-hidden' : ''
                      }`}
                    />
                    <span
                      className={
                        isCurrent
                          ? 'status-icon status-icon-current'
                          : isDone
                          ? 'status-icon status-icon-done'
                          : 'status-icon status-icon-pending'
                      }
                    >
                      {isDone ? <CheckOutlined /> : index + 1}
                    </span>
                    <span
                      className={`status-connector${isDone ? ' status-connector-done' : ''}${
                        isLast ? ' status-connector-hidden' : ''
                      }`}
                    />
                  </div>
                  <div className="lifecycle-status-title">{getStatusTitle(status)}</div>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    </div>
  );
};

export default VerificationPhaseStatus;
