/* eslint-disable @typescript-eslint/no-explicit-any */
import { useEffect } from 'react';
import { Button, Form, Input, InputNumber, Modal, Select } from 'antd';
import { CreditBalanceInterface } from '../Interfaces/creditBalance.interface';
import { addCommSep } from '../../../Definitions/Definitions/programme.definitions';

// Mongolia NCR demo: cross-border ITMO transfer request — a live credit
// leaving Mongolia's domestic stock via a bilateral Article 6.2 transfer,
// modeled on (but distinct from) cross-border retirement — see docs/DEVELOPMENT_LOG.md's
// Corresponding Adjustment correction note. Deliberately a separate,
// self-contained modal rather than a third mode bolted onto the already
// multi-purpose CreditActionModal (Transfer/Retirement), to keep those
// existing, working flows untouched.
interface InternationalTransferRequestModalProps {
  open: boolean;
  loading: boolean;
  data?: CreditBalanceInterface;
  onCancel: () => void;
  onSubmit: (values: {
    blockId: number;
    amount: number;
    country: string;
    organizationName: string;
    remarks?: string;
  }) => void;
  t: any;
}

// Kept in step with partyLabel() in Pages/CorrespondingAdjustment/caRegisterPage.tsx:
// labels are the same registry:ca.party.<key> entries it uses.
const BILATERAL_PARTNERS = [
  { labelKey: 'japan', value: 'JP' },
  { labelKey: 'singapore', value: 'SG' },
  { labelKey: 'switzerland', value: 'CH' },
  { labelKey: 'korea', value: 'KR' },
];

export const InternationalTransferRequestModal = ({
  open,
  loading,
  data,
  onCancel,
  onSubmit,
  t,
}: InternationalTransferRequestModalProps) => {
  const [form] = Form.useForm();

  useEffect(() => {
    if (open) {
      form.resetFields();
    }
  }, [open, form]);

  const handleFinish = (values: any) => {
    onSubmit({
      blockId: data?.id as unknown as number,
      amount: Number(values.amount),
      country: values.country,
      organizationName: values.organizationName,
      remarks: values.remarks,
    });
  };

  return (
    <Modal
      title={t('internationalTransfer')}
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
          <Form.Item
            label={t('receivingCountry')}
            name="country"
            rules={[{ required: true, message: t('required') }]}
          >
            <Select
              options={BILATERAL_PARTNERS.map((partner) => ({
                label: t(`registry:ca.party.${partner.labelKey}`),
                value: partner.value,
              }))}
              placeholder={t('receivingCountry')}
            />
          </Form.Item>
          <Form.Item
            label={t('receivingOrganization')}
            name="organizationName"
            rules={[{ required: true, message: t('required') }]}
          >
            <Input placeholder={t('receivingOrganization')} />
          </Form.Item>
          <Form.Item
            label={t('registry:creditTransfer.creditAmountWithMax', {
              label: t('creditAmount'),
              max: addCommSep(String(data.creditAmount)),
              interpolation: { escapeValue: false },
            })}
            name="amount"
            rules={[
              { required: true, message: t('required') },
              {
                validator: (_, value) => {
                  if (value === undefined || value === null) {
                    return Promise.resolve();
                  }
                  if (!Number.isInteger(Number(value)) || Number(value) <= 0) {
                    return Promise.reject(new Error(t('wrongInput')));
                  }
                  if (Number(value) > data.creditAmount) {
                    return Promise.reject(new Error(t('insufficientBalance')));
                  }
                  return Promise.resolve();
                },
              },
            ]}
          >
            <InputNumber style={{ width: '100%' }} />
          </Form.Item>
          <Form.Item label={t('remark')} name="remarks">
            <Input.TextArea />
          </Form.Item>
          <Form.Item>
            <Button htmlType="button" onClick={onCancel}>
              {t('view:cancel')}
            </Button>
            <Button
              className="mg-left-2"
              type="primary"
              htmlType="submit"
              loading={loading}
            >
              {t('internationalTransfer')}
            </Button>
          </Form.Item>
        </Form>
      )}
    </Modal>
  );
};

export default InternationalTransferRequestModal;
