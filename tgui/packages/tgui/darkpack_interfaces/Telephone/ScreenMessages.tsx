// THIS IS A DARKPACK UI FILE
import { useEffect, useRef, useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Box, Button, Icon, Stack } from 'tgui-core/components'; // CRIMSON EDIT ADDITION - phone media
import type { Data, NavigableApps } from '.';
import { PhotoPicker } from './PhotoPicker'; // CRIMSON EDIT ADDITION - phone media
import { ContactElement } from './ScreenContacts';

export const Keyboard = (props: { onClick?: (keyPressed: string) => void }) => {
  const { onClick } = props;
  const { act, data } = useBackend<Data>();
  const [caps, setCaps] = useState(false);
  const [showSymbols, setShowSymbols] = useState(false);
  const [cyrillic, setCyrillic] = useState(true);
  const [keyboardVisible, setKeyboardVisible] = useState(true);
  const keyHandler = (key: string) => {
    if (onClick) {
      onClick(key);
      // CRIMSON EDIT ADDITION START
      let sound: string | undefined;
      switch (key) {
        case 'Backspace':
          sound = 'del';
          break;
        case ' ':
          sound = 'spb';
          break;
        case 'Enter':
          sound = 'ret';
          break;
        default:
          sound = undefined;
      }
      // CRIMSON EDIT ADDITION END
      act('keyboard_click', { sound }); // CRIMSON EDIT ADDITION - ORIGINAL: act('keyboard_click');
    }
  };

  // keyboard rows
  const latin_row1 = ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'];
  const latin_row2 = ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'];
  const latin_row3 = ['Z', 'X', 'C', 'V', 'B', 'N', 'M'];

  const cyrillic_row1 = [
    'Й',
    'Ц',
    'У',
    'К',
    'Е',
    'Н',
    'Г',
    'Ш',
    'Щ',
    'З',
    'Х',
    'Ъ',
  ];
  const cyrillic_row2 = [
    'Ф',
    'Ы',
    'В',
    'А',
    'П',
    'Р',
    'О',
    'Л',
    'Д',
    'Ж',
    'Э',
    'Ё',
  ];
  const cyrillic_row3 = ['Я', 'Ч', 'С', 'М', 'И', 'Т', 'Ь', 'Б', 'Ю'];

  const letters_row1 = cyrillic ? cyrillic_row1 : latin_row1;
  const letters_row2 = cyrillic ? cyrillic_row2 : latin_row2;
  const letters_row3 = cyrillic ? cyrillic_row3 : latin_row3;

  const narrowKeys = cyrillic && !showSymbols;
  const letterKeyWidth = narrowKeys ? 1.4 : 1.8;
  const sideKeyWidth = narrowKeys ? 2.2 : 3;

  const symbols_row1 = ['[', ']', '{', '}', '#', '%', '^', '*', '+', '='];
  const symbols_row2 = ['_', '\\', '|', '~', '<', '>', '€', '£', '¥'];
  const symbols_row3 = ['`', ';', ':', '"', "'", '/', '?'];

  const row1 = showSymbols ? symbols_row1 : letters_row1;
  const row2 = showSymbols ? symbols_row2 : letters_row2;
  const row3 = showSymbols ? symbols_row3 : letters_row3;

  const numberKeyboard = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'];
  const symbolKeyboard = ['!', '@', '#', '$', '%', '^', '&', '*', '(', ')'];
  const activeKeyboard = showSymbols ? symbolKeyboard : numberKeyboard; //swap the above keyboard rows

  return (
    <Stack vertical fill backgroundColor="#aed7ff" pt={1} pb={1}>
      <Stack.Item>
        <Stack align="center" justify="center">
          <Box
            width={1.8}
            height={2}
            backgroundColor="#beecff"
            textColor="#000"
            fontSize={1.2}
            style={{
              borderRadius: '4px',
              cursor: 'pointer',
            }}
            onClick={() => setKeyboardVisible(!keyboardVisible)}
          >
            <Stack fill align="center" justify="center">
              <Stack.Item>
                <Icon name={keyboardVisible ? 'chevron-down' : 'chevron-up'} />
              </Stack.Item>
            </Stack>
          </Box>
        </Stack>
      </Stack.Item>
      {keyboardVisible && (
        <>
          <Stack.Item>
            <Stack align="center" justify="center">
              {activeKeyboard.map((numberKey) => (
                <Stack.Item
                  key={numberKey}
                  onClick={() => keyHandler(numberKey)}
                  style={{ cursor: 'pointer' }}
                >
                  <Box
                    inline
                    width={1.8}
                    height={2}
                    backgroundColor="#beecff"
                    textColor="#000"
                    fontSize={1.2}
                    style={{
                      borderRadius: '4px',
                    }}
                  >
                    <Stack fill align="center" justify="center">
                      <Stack.Item>{numberKey}</Stack.Item>
                    </Stack>
                  </Box>
                </Stack.Item>
              ))}
            </Stack>
          </Stack.Item>
          <Stack.Item>
            <Stack fill align="center" justify="center">
              {row1.map((key) => {
                if (!caps) {
                  key = key.toLowerCase();
                }
                return (
                  <Stack.Item
                    key={key}
                    onClick={() => keyHandler(key)}
                    style={{ cursor: 'pointer' }}
                  >
                    <Box
                      inline
                      width={letterKeyWidth}
                      height={2.4}
                      backgroundColor="#d5ffff"
                      textColor="#000"
                      fontSize={1.2}
                      style={{
                        borderRadius: '4px',
                      }}
                    >
                      <Stack fill align="center" justify="center">
                        <Stack.Item>{key}</Stack.Item>
                      </Stack>
                    </Box>
                  </Stack.Item>
                );
              })}
            </Stack>
          </Stack.Item>
          <Stack.Item>
            <Stack fill align="center" justify="center">
              {row2.map((key) => {
                if (!caps) {
                  key = key.toLowerCase();
                }
                return (
                  <Stack.Item
                    key={key}
                    onClick={() => keyHandler(key)}
                    style={{ cursor: 'pointer' }}
                  >
                    <Box
                      inline
                      width={letterKeyWidth}
                      height={2.4}
                      backgroundColor="#d5ffff"
                      textColor="#000"
                      fontSize={1.2}
                      style={{
                        borderRadius: '4px',
                      }}
                    >
                      <Stack fill align="center" justify="center">
                        <Stack.Item>{key}</Stack.Item>
                      </Stack>
                    </Box>
                  </Stack.Item>
                );
              })}
            </Stack>
          </Stack.Item>
          <Stack.Item>
            <Stack fill align="center" justify="center">
              <Stack.Item>
                <Box
                  inline
                  width={sideKeyWidth}
                  height={2.4}
                  backgroundColor="#beecff"
                  textColor="#000"
                  fontSize={1.2}
                  style={{
                    borderRadius: '4px',
                    cursor: 'pointer',
                  }}
                  onClick={() => setCaps((x) => !x)}
                >
                  <Stack fill align="center" justify="center">
                    <Stack.Item>
                      <Icon name="arrow-up" color={caps ? 'blue' : 'black'} />
                    </Stack.Item>
                  </Stack>
                </Box>
              </Stack.Item>
              {row3.map((key) => {
                if (!caps) {
                  key = key.toLowerCase();
                }
                return (
                  <Stack.Item
                    key={key}
                    onClick={() => keyHandler(key)}
                    style={{ cursor: 'pointer' }}
                  >
                    <Box
                      inline
                      width={letterKeyWidth}
                      height={2.4}
                      backgroundColor="#d5ffff"
                      textColor="#000"
                      fontSize={1.2}
                      style={{
                        borderRadius: '4px',
                      }}
                    >
                      <Stack fill align="center" justify="center">
                        <Stack.Item>{key}</Stack.Item>
                      </Stack>
                    </Box>
                  </Stack.Item>
                );
              })}
              <Stack.Item
                style={{ cursor: 'pointer' }}
                onClick={() => keyHandler('Backspace')}
              >
                <Box
                  inline
                  width={sideKeyWidth}
                  height={2.4}
                  backgroundColor="#beecff"
                  textColor="#000"
                  fontSize={1.2}
                  style={{
                    borderRadius: '4px',
                  }}
                >
                  <Stack fill align="center" justify="center">
                    <Stack.Item>
                      <Icon name="delete-left" />
                    </Stack.Item>
                  </Stack>
                </Box>
              </Stack.Item>
            </Stack>
          </Stack.Item>
          <Stack.Item>
            <Stack fill align="center" justify="center">
              <Stack.Item
                style={{ cursor: 'pointer' }}
                onClick={() => setShowSymbols(!showSymbols)}
              >
                <Box
                  inline
                  width={3}
                  height={2.4}
                  backgroundColor="#beecff"
                  textColor="#000"
                  fontSize={1.2}
                  style={{
                    borderRadius: '4px',
                  }}
                >
                  <Stack fill align="center" justify="center">
                    <Stack.Item>
                      {showSymbols ? (cyrillic ? 'АБВ' : 'ABC') : '?123'}
                    </Stack.Item>
                  </Stack>
                </Box>
              </Stack.Item>
              <Stack.Item
                style={{ cursor: 'pointer' }}
                onClick={() => setCyrillic((x) => !x)}
              >
                <Box
                  inline
                  width={1.8}
                  height={2.4}
                  backgroundColor="#beecff"
                  textColor="#000"
                  fontSize={0.9}
                  style={{
                    borderRadius: '4px',
                  }}
                >
                  <Stack fill align="center" justify="center">
                    <Stack.Item>{cyrillic ? 'РУ' : 'EN'}</Stack.Item>
                  </Stack>
                </Box>
              </Stack.Item>
              <Stack.Item
                style={{ cursor: 'pointer' }}
                onClick={() => keyHandler(',')}
              >
                <Box
                  inline
                  width={1.8}
                  height={2.4}
                  backgroundColor="#d5ffff"
                  textColor="#000"
                  fontSize={1.2}
                  style={{
                    borderRadius: '4px',
                  }}
                >
                  <Stack fill align="center" justify="center">
                    <Stack.Item>,</Stack.Item>
                  </Stack>
                </Box>
              </Stack.Item>
              <Stack.Item
                style={{ cursor: 'pointer' }}
                onClick={() => keyHandler(' ')}
              >
                <Box
                  width={8.7}
                  height={2.4}
                  backgroundColor="#d5ffff"
                  textColor="#000"
                  fontSize={1.2}
                  style={{
                    borderRadius: '4px',
                  }}
                >
                  {' '}
                </Box>
              </Stack.Item>
              <Stack.Item
                style={{ cursor: 'pointer' }}
                onClick={() => keyHandler('.')}
              >
                <Box
                  inline
                  width={1.8}
                  height={2.4}
                  backgroundColor="#d5ffff"
                  textColor="#000"
                  fontSize={1.2}
                  style={{
                    borderRadius: '4px',
                  }}
                >
                  <Stack fill align="center" justify="center">
                    <Stack.Item>.</Stack.Item>
                  </Stack>
                </Box>
              </Stack.Item>
              <Stack.Item
                style={{ cursor: 'pointer' }}
                onClick={() => keyHandler('Enter')}
              >
                <Box
                  inline
                  width={3}
                  height={2.4}
                  backgroundColor="#beecff"
                  textColor="#000"
                  fontSize={1.2}
                  style={{
                    borderRadius: '4px',
                  }}
                >
                  <Stack fill align="center" justify="center">
                    <Stack.Item>
                      <Icon name="arrow-turn-down" rotation={90} />
                    </Stack.Item>
                  </Stack>
                </Box>
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </>
      )}
    </Stack>
  );
};

export const ScreenMessages = (props: {
  enteredNumber: string;
  setEnteredNumber: React.Dispatch<React.SetStateAction<string>>;
  setApp: React.Dispatch<React.SetStateAction<NavigableApps | null>>;
}) => {
  const { act, data } = useBackend<Data>();

  const {
    my_number,
    published_numbers,
    our_contacts,
    our_blocked_contacts,
    current_conversation_messages,
    conversations,
    date,
  } = data;
  const { enteredNumber, setEnteredNumber, setApp } = props;

  const [selectedContact, setSelectedContact] = useState<string | null>(null);
  const [messageText, setMessageText] = useState('');
  // CRIMSON EDIT ADDITION START - phone media
  const [pickingPhoto, setPickingPhoto] = useState(false);
  const [creatingGroup, setCreatingGroup] = useState(false);
  const [groupName, setGroupName] = useState('');
  const [groupNumbers, setGroupNumbers] = useState<string[]>([]);
  const [showMembers, setShowMembers] = useState(false);
  const [memberNumber, setMemberNumber] = useState('');
  const [groupText, setGroupText] = useState('');
  const currentGroup = data.current_group;
  // CRIMSON EDIT ADDITION END - phone media
  const messagesContainerRef = useRef<HTMLDivElement>(null);
  const prevMessageCountRef = useRef<number>(0);

  useEffect(() => {
    if (enteredNumber && !selectedContact) {
      setSelectedContact(enteredNumber);
      act('view_group', { group: null }); // CRIMSON EDIT ADDITION - phone media
      act('view_conversation', { contact_number: enteredNumber });
      setEnteredNumber('');
    }
  }, [enteredNumber, selectedContact, setEnteredNumber, act]);

  // keep scrollin scrollin scrollin scrollin
  useEffect(() => {
    const messageCount = current_conversation_messages?.length || 0;
    if (
      messagesContainerRef.current &&
      messageCount > prevMessageCountRef.current
    ) {
      messagesContainerRef.current.scrollTop =
        messagesContainerRef.current.scrollHeight;
    }
    prevMessageCountRef.current = messageCount;
  }, [current_conversation_messages]);
  // CRIMSON EDIT ADDITION START - phone media
  useEffect(() => {
    if (currentGroup && messagesContainerRef.current) {
      messagesContainerRef.current.scrollTop =
        messagesContainerRef.current.scrollHeight;
    }
  }, [currentGroup?.id, currentGroup?.messages.length]);
  // CRIMSON EDIT ADDITION END - phone media

  useEffect(() => {
    if (selectedContact && messagesContainerRef.current) {
      messagesContainerRef.current.scrollTop =
        messagesContainerRef.current.scrollHeight;
    }
  }, [selectedContact]);

  const handleKeyPress = (key: string) => {
    if (key === 'Backspace') {
      setMessageText((prev) => prev.slice(0, -1));
    } else if (key === 'Enter') {
      handleSend();
    } else {
      setMessageText((prev) => prev + key);
    }
  };

  const handleSend = () => {
    if (messageText && selectedContact) {
      act('send_message', {
        contact_number: selectedContact,
        message_text: messageText,
      });
      setMessageText('');
    }
  };

  // CRIMSON EDIT ADDITION START - phone media
  const handlePhoto = (id: number) => {
    if (selectedContact) {
      act('send_photo_message', { contact_number: selectedContact, photo: id });
    } else if (currentGroup) {
      act('group_send_photo', { group: currentGroup.id, photo: id });
    }
    setPickingPhoto(false);
  };
  const handleGroupKeyPress = (key: string) => {
    if (key === 'Backspace') {
      setGroupText((prev) => prev.slice(0, -1));
    } else if (key !== 'Enter') {
      setGroupText((prev) => prev + key);
    } else if (groupText.trim() && currentGroup) {
      act('group_send', { group: currentGroup.id, message_text: groupText });
      setGroupText('');
    }
  };
  // CRIMSON EDIT ADDITION END - phone media
  const handleSelectContact = (contactNumber: string) => {
    setSelectedContact(contactNumber);
    act('view_group', { group: null }); // CRIMSON EDIT ADDITION - phone media
    act('view_conversation', { contact_number: contactNumber });
  };

  useEffect(() => {
    if (selectedContact) {
      const conv = conversations.find((c) => c.number === selectedContact);
      if (conv) {
        const seenConversations = JSON.parse(
          localStorage.getItem('seen_conversations') || '{}',
        );
        seenConversations[selectedContact] = conv.last_timestamp;
        localStorage.setItem(
          'seen_conversations',
          JSON.stringify(seenConversations),
        ); // updating this removes the unread badge
      }
    }
  }, [selectedContact, conversations]);

  const getContactName = (contactNumber: string) => {
    const contact = our_contacts.find((c) => c.number === contactNumber);
    if (contact) return contact.name;
    const published = published_numbers.find((p) => p.number === contactNumber);
    if (published) return published.name;
    // CORVAX EDIT ADD START - BANK_SMS: service senders (the bank) are named by the server
    const conversation = conversations.find((c) => c.number === contactNumber);
    if (conversation?.contact_name) return conversation.contact_name;
    // CORVAX EDIT ADD END
    return contactNumber;
  };
  // largely copy pasted from screencontacts.tsx
  if (selectedContact) {
    return (
      <Stack vertical fill backgroundColor="#fff" textColor="#000">
        <Stack.Item backgroundColor="#0069ff" textColor="#fff" p={1}>
          <Stack align="center">
            <Icon
              name="arrow-left"
              onClick={() => setSelectedContact(null)}
              style={{ cursor: 'pointer' }}
            />
            <Stack.Item grow>{getContactName(selectedContact)}</Stack.Item>
          </Stack>
        </Stack.Item>

        <Stack.Item grow style={{ overflow: 'hidden' }}>
          <div
            ref={messagesContainerRef}
            style={{
              overflowY: 'auto',
              height: '100%',
              scrollbarWidth: 'none',
              msOverflowStyle: 'none',
            }}
            className="hide-scrollbar"
          >
            <style>{`
              .hide-scrollbar::-webkit-scrollbar {
                display: none;
              }
            `}</style>
            <Box fontSize={0.8} textAlign="center" textColor="#969696">
              {date}
            </Box>
            {current_conversation_messages?.map((msg, idx) => (
              // flex-end for INCOMING, flex-start for OUTGOING. left and right sides
              <Stack
                key={idx}
                mb={1}
                p={1}
                justify={msg.is_outgoing ? 'flex-end' : 'flex-start'}
              >
                <Box
                  backgroundColor={msg.is_outgoing ? '#0069ff' : '#e0e0e0'} //TODO maybe change this to green if we do expensive vs cheap phones
                  textColor={msg.is_outgoing ? '#fff' : '#000'}
                  p={1}
                  style={{
                    borderRadius: '8px',
                    maxWidth: '70%',
                    wordWrap: 'break-word',
                  }}
                >
                  {/* CRIMSON EDIT ADDITION START - phone media */}
                  {msg.photo ? (
                    <img
                      src={msg.photo}
                      alt="Фотография"
                      style={{
                        maxWidth: '100%',
                        width: '9em',
                        imageRendering: 'pixelated',
                      }}
                    />
                  ) : (
                    msg.message_text
                  )}
                  {/* CRIMSON EDIT ADDITION END - phone media */}
                  <Box
                    textAlign={msg.is_outgoing ? 'right' : 'left'}
                    fontSize={0.7}
                    mt={0.5}
                    textColor={msg.is_outgoing ? '#ffffff' : '#303030'}
                  >
                    {msg.time}
                  </Box>
                </Box>
              </Stack>
            ))}
          </div>
        </Stack.Item>
        <Stack.Item
          p={1}
          backgroundColor="#f0f0f0"
          style={{ borderTop: '1px solid #ddd' }}
        >
          <style>{`
            @keyframes blink {
              0%, 50% { opacity: 1; }
              51%, 100% { opacity: 0; }
            }
            .cursor {
              display: inline-block;
              animation: blink 1s infinite;
              margin-left: 2px;
            }
          `}</style>
          {/* CRIMSON EDIT ADDITION START - phone media */}
          <Stack align="center">
            <Stack.Item grow>
              <Box
                p={0.5}
                style={{
                  backgroundColor: '#fff',
                  borderRadius: '4px',
                  border: '1px solid #ccc',
                  minHeight: '2.5em',
                }}
              >
                {messageText}
                {messageText.length === 0 && selectedContact && (
                  <span className="cursor">|</span>
                )}
              </Box>
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="image"
                tooltip="Прикрепить фото"
                onClick={() => setPickingPhoto(true)}
              />
            </Stack.Item>
          </Stack>
          {/* CRIMSON EDIT ADDITION END - phone media */}
        </Stack.Item>
        <Stack.Item mb={6}>
          <Keyboard onClick={handleKeyPress} />
        </Stack.Item>
        {/* CRIMSON EDIT ADDITION START - phone media */}
        {pickingPhoto && (
          <PhotoPicker
            photos={data.phone_photos}
            onClose={() => setPickingPhoto(false)}
            onPick={(photo) => handlePhoto(photo.id)}
          />
        )}
        {/* CRIMSON EDIT ADDITION END - phone media */}
      </Stack>
    );
  }

  // CRIMSON EDIT ADDITION START - phone media
  if (currentGroup) {
    const availableContacts = our_contacts.filter(
      (contact) =>
        !currentGroup.members.some(
          (member) => member.number === contact.number,
        ),
    );
    return (
      <Stack vertical fill backgroundColor="#fff" textColor="#000">
        <Stack.Item backgroundColor="#0069ff" textColor="#fff" p={1}>
          <Stack align="center">
            <Icon
              name="arrow-left"
              onClick={() => {
                act('view_group', { group: null });
                setShowMembers(false);
              }}
              style={{ cursor: 'pointer' }}
            />
            <Stack.Item grow>
              {currentGroup.name} ({currentGroup.members.length})
            </Stack.Item>
            <Button
              icon="users"
              tooltip="Участники"
              onClick={() => setShowMembers(!showMembers)}
            />
          </Stack>
        </Stack.Item>
        {showMembers ? (
          <Stack.Item grow overflowY="auto" p={1}>
            {currentGroup.members.map((member) => (
              <Box key={member.number} p={0.5}>
                {member.name} ({member.number})
              </Box>
            ))}
            {currentGroup.members.length < data.group_max_members && (
              <>
                <select
                  value={memberNumber}
                  onChange={(event) => setMemberNumber(event.target.value)}
                  style={{ width: '100%' }}
                >
                  <option value="">Выберите контакт</option>
                  {availableContacts.map((contact) => (
                    <option key={contact.number} value={contact.number}>
                      {contact.name}
                    </option>
                  ))}
                </select>
                <input
                  value={memberNumber}
                  onChange={(event) => setMemberNumber(event.target.value)}
                  placeholder="Номер"
                  style={{ width: '100%' }}
                />
                <Button
                  disabled={!memberNumber.trim()}
                  onClick={() => {
                    act('group_add_member', {
                      group: currentGroup.id,
                      number: memberNumber.trim(),
                    });
                    setMemberNumber('');
                  }}
                >
                  Добавить участника
                </Button>
              </>
            )}
            <Box mt={2}>
              <Button
                color="red"
                onClick={() => {
                  act('group_leave', { group: currentGroup.id });
                  setShowMembers(false);
                }}
              >
                Выйти из чата
              </Button>
            </Box>
          </Stack.Item>
        ) : (
          <>
            <Stack.Item grow style={{ overflow: 'hidden' }}>
              <div
                ref={messagesContainerRef}
                style={{ overflowY: 'auto', height: '100%' }}
              >
                {currentGroup.messages.map((msg, index) =>
                  msg.system ? (
                    <Box key={index} textAlign="center" color="#888" p={1}>
                      {msg.message_text}
                    </Box>
                  ) : (
                    <Stack
                      key={index}
                      p={1}
                      justify={msg.is_outgoing ? 'flex-end' : 'flex-start'}
                    >
                      <Box
                        backgroundColor={
                          msg.is_outgoing ? '#0069ff' : '#e0e0e0'
                        }
                        textColor={msg.is_outgoing ? '#fff' : '#000'}
                        p={1}
                        style={{
                          borderRadius: '8px',
                          maxWidth: '75%',
                          wordBreak: 'break-word',
                        }}
                      >
                        {!msg.is_outgoing && (
                          <Box bold fontSize={0.8}>
                            {msg.sender_name}
                          </Box>
                        )}
                        {msg.photo ? (
                          <img
                            src={msg.photo}
                            alt="Фотография"
                            style={{
                              maxWidth: '100%',
                              width: '9em',
                              imageRendering: 'pixelated',
                            }}
                          />
                        ) : (
                          msg.message_text
                        )}
                        <Box textAlign="right" fontSize={0.7}>
                          {msg.time}
                        </Box>
                      </Box>
                    </Stack>
                  ),
                )}
              </div>
            </Stack.Item>
            <Stack.Item
              p={1}
              backgroundColor="#f0f0f0"
              style={{ borderTop: '1px solid #ddd' }}
            >
              <style>{`
                @keyframes blink {
                  0%, 50% { opacity: 1; }
                  51%, 100% { opacity: 0; }
                }
                .cursor {
                  display: inline-block;
                  animation: blink 1s infinite;
                  margin-left: 2px;
                }
              `}</style>
              <Stack align="center">
                <Stack.Item grow>
                  <Box
                    p={0.5}
                    style={{
                      backgroundColor: '#fff',
                      borderRadius: '4px',
                      border: '1px solid #ccc',
                      minHeight: '2.5em',
                      wordBreak: 'break-word',
                    }}
                  >
                    {groupText}
                    {groupText.length === 0 && (
                      <span className="cursor">|</span>
                    )}
                  </Box>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="image"
                    tooltip="Прикрепить фото"
                    onClick={() => setPickingPhoto(true)}
                  />
                </Stack.Item>
              </Stack>
            </Stack.Item>
            <Stack.Item>
              <Keyboard onClick={handleGroupKeyPress} />
            </Stack.Item>
          </>
        )}
        <Stack.Item mb={6} />
        {pickingPhoto && (
          <PhotoPicker
            photos={data.phone_photos}
            onClose={() => setPickingPhoto(false)}
            onPick={(photo) => handlePhoto(photo.id)}
          />
        )}
      </Stack>
    );
  }

  if (creatingGroup) {
    const selectable = our_contacts.filter(
      (contact) => contact.number !== my_number,
    );
    return (
      <Stack vertical fill backgroundColor="#fff" textColor="#000">
        <Stack.Item backgroundColor="#0069ff" textColor="#fff" p={1}>
          <Icon
            name="arrow-left"
            onClick={() => setCreatingGroup(false)}
            style={{ cursor: 'pointer' }}
          />{' '}
          Новый чат
        </Stack.Item>
        <Stack.Item p={1}>
          <input
            value={groupName}
            onChange={(event) => setGroupName(event.target.value)}
            placeholder="Название чата"
            style={{ width: '100%' }}
          />
          <Box mt={1}>
            Участники ({groupNumbers.length + 1}/{data.group_max_members})
          </Box>
        </Stack.Item>
        <Stack.Item grow overflowY="auto" p={1}>
          {selectable.map((contact) => (
            <Box key={contact.number} p={0.5}>
              <label>
                <input
                  type="checkbox"
                  checked={groupNumbers.includes(contact.number)}
                  disabled={
                    !groupNumbers.includes(contact.number) &&
                    groupNumbers.length + 1 >= data.group_max_members
                  }
                  onChange={(event) =>
                    setGroupNumbers(
                      event.target.checked
                        ? [...groupNumbers, contact.number]
                        : groupNumbers.filter(
                            (number) => number !== contact.number,
                          ),
                    )
                  }
                />{' '}
                {contact.name} ({contact.number})
              </label>
            </Box>
          ))}
        </Stack.Item>
        <Stack.Item mb={6} p={1}>
          <Button
            color="blue"
            disabled={!groupName.trim() || !groupNumbers.length}
            onClick={() => {
              act('group_create', {
                name: groupName.trim(),
                numbers: groupNumbers,
              });
              setCreatingGroup(false);
              setGroupName('');
              setGroupNumbers([]);
            }}
          >
            Создать чат
          </Button>
        </Stack.Item>
      </Stack>
    );
  }
  // CRIMSON EDIT ADDITION END - phone media

  // CRIMSON EDIT ADDITION START - phone media
  const seenConversations = JSON.parse(
    localStorage.getItem('seen_conversations') || '{}',
  );
  const entries = [
    ...conversations
      .filter((conversation) => conversation.number !== my_number)
      .map((conversation) => ({
        kind: 'contact' as const,
        id: conversation.number,
        name: getContactName(conversation.number),
        lastMessage: conversation.last_message_text,
        timestamp: conversation.last_timestamp,
        isUnread:
          !seenConversations[conversation.number] ||
          conversation.last_timestamp > seenConversations[conversation.number],
      })),
    ...data.group_chats.map((group) => ({
      kind: 'group' as const,
      id: group.id,
      name: group.name,
      count: group.members.length,
      lastMessage: group.last_message_text,
      timestamp: group.last_timestamp,
    })),
  ].sort((a, b) => b.timestamp - a.timestamp);

  return (
    <Stack vertical fill backgroundColor="#fff" textColor="#000">
      <Stack.Item backgroundColor="#0069ff" textColor="#fff" p={1}>
        <Stack align="center">
          <Icon
            name="arrow-left"
            onClick={() => setApp(null)}
            style={{ cursor: 'pointer' }}
          />
          <Stack.Item grow>Сообщения</Stack.Item>
          <Button icon="plus" onClick={() => setCreatingGroup(true)}>
            Новый чат
          </Button>
        </Stack>
      </Stack.Item>
      <Stack.Item grow overflowY="auto">
        {entries.length ? (
          entries.map((entry) =>
            entry.kind === 'contact' ? (
              <ContactElement
                contact={{ name: entry.name, number: entry.id }}
                key={`contact:${entry.id}`}
                onClick={() => handleSelectContact(entry.id)}
                time={entry.lastMessage || entry.id}
                isUnread={!!entry.isUnread}
              />
            ) : (
              <Box
                key={`group:${entry.id}`}
                p={1}
                style={{ borderBottom: '1px solid #ddd', cursor: 'pointer' }}
                onClick={() => {
                  setSelectedContact(null);
                  setShowMembers(false);
                  act('view_group', { group: entry.id });
                }}
              >
                <Icon name="users" mr={1} />
                <Box as="span" bold>
                  {entry.name} ({entry.count})
                </Box>
                <Box color="#888" mt={0.5}>
                  {entry.lastMessage}
                </Box>
              </Box>
            ),
          )
        ) : (
          <Box p={1} textAlign="center" textColor="#969696">
            Переписок пока нет
          </Box>
        )}
      </Stack.Item>
    </Stack>
  );
  // CRIMSON EDIT ADDITION END - phone media
};
