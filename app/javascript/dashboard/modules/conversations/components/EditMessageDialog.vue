<script setup>
// Local customization: administrator-only correction of sent message text
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useStore } from 'vuex';
import { useAlert } from 'dashboard/composables';

import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';

const props = defineProps({
  conversationId: { type: [Number, String], required: true },
  messageId: { type: [Number, String], required: true },
  content: { type: String, required: true },
  isEmailInbox: { type: Boolean, default: false },
  isPrivate: { type: Boolean, default: false },
});

const { t } = useI18n();
const store = useStore();
const dialogRef = ref(null);
const isLoading = ref(false);
const draft = ref('');

const isUnchanged = computed(
  () => !draft.value.trim() || draft.value === props.content
);

const description = computed(() => {
  if (props.isPrivate) return t('CONVERSATION.CONTEXT_MENU.EDIT_MESSAGE.NOTE');
  if (props.isEmailInbox) {
    return t('CONVERSATION.CONTEXT_MENU.EDIT_MESSAGE.EMAIL_WARNING');
  }
  return t('CONVERSATION.CONTEXT_MENU.EDIT_MESSAGE.CHANNEL_WARNING');
});

const open = () => {
  draft.value = props.content;
  dialogRef.value?.open();
};

const handleConfirm = async () => {
  if (isUnchanged.value) return;

  isLoading.value = true;
  try {
    await store.dispatch('editMessageContent', {
      conversationId: props.conversationId,
      messageId: props.messageId,
      content: draft.value,
    });
    useAlert(t('CONVERSATION.CONTEXT_MENU.EDIT_MESSAGE.SUCCESS'));
    dialogRef.value?.close();
  } catch {
    useAlert(t('CONVERSATION.CONTEXT_MENU.EDIT_MESSAGE.ERROR'));
  } finally {
    isLoading.value = false;
  }
};

defineExpose({ open });
</script>

<template>
  <Dialog
    ref="dialogRef"
    :title="t('CONVERSATION.CONTEXT_MENU.EDIT_MESSAGE.TITLE')"
    :description="description"
    :confirm-button-label="t('CONVERSATION.CONTEXT_MENU.EDIT_MESSAGE.SAVE')"
    :is-loading="isLoading"
    :disable-confirm-button="isUnchanged"
    @confirm="handleConfirm"
  >
    <TextArea
      v-model="draft"
      class="w-full"
      :max-length="150000"
      min-height="8rem"
      max-height="24rem"
      auto-height
      resize
      autofocus
    />
  </Dialog>
</template>
