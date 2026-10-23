/* eslint-disable @typescript-eslint/no-explicit-any */
import { useEffect, useState } from 'react';
import { Button, Form, Input, Modal } from 'antd';
import { InternationalTransferInterface } from '../Interfaces/internationalTransfer.interface';
import { DualSignoffPanel } from '../../../Components/DualSignoffPanel/dualSignoffPanel';

export enum InternationalTransferProceedAction {
  ACCEPT = 'ACCEPT',
  REJECT = 'REJECT',
  CANCEL = 'CANCEL',
}

// Mongolia NCR demo: DNA accept/reject (or PD cancel) on a pending
// cross-border ITMO transfer request. Tier 3 (report Section 5.2, step
// 2) gates the Accept button via the same DualSignoffPanel/
// ApprovalGateService infrastructure Phase 1 built — reused here with a
// new INTERNATIONAL_TRANSFER target type, separate from the Tier 4
// CA_ENTRY gate that fires after a successful accept. See docs/DEVELOPMENT_LOG.md's
// Corresponding Adjustment correction note.
interface InternationalTransferActionModalProps {
  open: boolean;
  loading: boolean;
  action?: InternationalTransferProceedAction;
  data?: InternationalTransferInterface;
  onCancel: () => void;
  onSubmit: (
    transactionId: string,
    action: InternationalTransferProceedAction,
    remarks?: string
  ) => void;
  t: any;
}

export const InternationalTransferActionModal = ({
  open,
  loading,
  action,
  data,
  onCancel,
  onSubmit,
  t,
}: InternationalTransferActionModalProps) => {
  const [form] = Form.useForm();
  const [dualSignoffReady, setDualSignoffReady] = useState(false);

  useEffect(() => {
    if (open) {
      form.resetFields();
      setDualSignoffReady(false);
    }
  }, [open, form]);

  const remarkRequired = action !== InternationalTransferProceedAction.ACCEPT;

  const handleFinish = (values: any) => {
    if (data) {
      onSubmit(data.id, action as InternationalTransferProceedAction, values.remarks);
    }
  };

  const title =
    action === InternationalTransferProceedAction.ACCEPT
      ? t('acceptInternationalTransferRequest')
      : action === InternationalTransferProceedAction.REJECT
      ? t('areYouSureWantToReject')
      : t('areYouSureWantToCancel');

  return (
    <Modal
      title={title}
      open={open}
      width={Math.min(430, window.innerWidth)}
      centered
      footer={null}
      onCancel={onCancel}
      destroyOnClose
    >
      {data && (
        <Form form={form} layout="vertical" onFinish={handleFinish}>
          <Form.Item label={t('project')}>
            <Input value={data.projectName} disabled />
          </Form.Item>
          <Form.Item label={t('receivingCountry')}>
            <Input value={data.country} disabled />
          </Form.Item>
          <Form.Item label={t('receivingOrganization')}>
            <Input value={data.organizationName} disabled />
          </Form.Item>
          <Form.Item label={t('creditAmount')}>
            <Input value={data.creditAmount} disabled />
          </Form.Item>
          <Form.Item
            label={t('remark')}
            name="remarks"
            rules={[{ required: remarkRequired, message: t('required') }]}
          >
            <Input.TextArea />
          </Form.Item>

          {action === InternationalTransferProceedAction.ACCEPT && (
            <DualSignoffPanel
              targetType="INTERNATIONAL_TRANSFER"
              targetRef={data.id}
              onReadyChange={setDualSignoffReady}
            />
          )}

          <Form.Item style={{ marginTop: 16 }}>
            <Button htmlType="button" onClick={onCancel}>
              {t('view:cancel')}
            </Button>
            <Button
              className="mg-left-2"
              type="primary"
              htmlType="submit"
              loading={loading}
              disabled={
                action === InternationalTransferProceedAction.ACCEPT &&
                !dualSignoffReady
              }
            >
              {t('proceed')}
            </Button>
          </Form.Item>
        </Form>
      )}
    </Modal>
  );
};

export default InternationalTransferActionModal;
