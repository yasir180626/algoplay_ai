using System;
using System.Collections.Generic;
using UnityEngine;

public class CharacterManager : MonoBehaviour
{
    [Serializable]
    private sealed class CharacterPrefab
    {
        public string characterId;
        public GameObject prefab;
    }

    public static CharacterManager Instance { get; private set; }

    [SerializeField] private List<CharacterPrefab> characters = new List<CharacterPrefab>();
    [SerializeField] private Transform spawnPoint;
    [SerializeField] private Camera gameplayCamera;
    [SerializeField] private string cameraTargetName = "CameraTarget";
    [SerializeField] private Vector3 cameraOffset = new Vector3(0f, 3f, -6f);
    [SerializeField] private Vector3 lookOffset = new Vector3(0f, 1f, 0f);

    private GameObject activeCharacter;
    private string activeCharacterId;

    private void Awake()
    {
        if (Instance != null && Instance != this)
        {
            Destroy(gameObject);
            return;
        }

        Instance = this;
        DontDestroyOnLoad(gameObject);
    }

    private void Start()
    {
        SetCharacter(PlayerPrefs.GetString("active_character", "timo"));
    }

    private void OnDestroy()
    {
        if (Instance == this)
        {
            Instance = null;
        }
    }

    public void SetCharacter(string characterId)
    {
        string normalizedId = string.IsNullOrWhiteSpace(characterId)
            ? "timo"
            : characterId.Trim().ToLowerInvariant();

        if (activeCharacter != null && activeCharacterId == normalizedId)
        {
            return;
        }

        CharacterPrefab selected = characters.Find(
            entry => entry != null &&
                string.Equals(entry.characterId, normalizedId, StringComparison.OrdinalIgnoreCase));
        if (selected == null || selected.prefab == null)
        {
            Debug.LogError("Character prefab is not configured for id: " + normalizedId);
            return;
        }

        if (activeCharacter != null)
        {
            Destroy(activeCharacter);
        }

        Vector3 position = spawnPoint != null ? spawnPoint.position : Vector3.zero;
        Quaternion rotation = spawnPoint != null ? spawnPoint.rotation : Quaternion.identity;
        activeCharacter = Instantiate(selected.prefab, position, rotation);
        activeCharacterId = normalizedId;
        PlayerPrefs.SetString("active_character", normalizedId);
        PlayerPrefs.Save();

        Animator animator = activeCharacter.GetComponentInChildren<Animator>(true);
        if (animator != null)
        {
            animator.enabled = true;
            animator.Rebind();
            animator.Update(0f);
        }

        SyncCamera(activeCharacter.transform);
    }

    public void MoveCharacterTo(Transform destination)
    {
        if (activeCharacter == null || destination == null)
        {
            return;
        }

        activeCharacter.transform.SetPositionAndRotation(
            destination.position,
            destination.rotation);
        SyncCamera(activeCharacter.transform);
    }

    private void SyncCamera(Transform characterRoot)
    {
        if (gameplayCamera == null)
        {
            gameplayCamera = Camera.main;
        }

        if (gameplayCamera == null)
        {
            return;
        }

        Transform target = FindChild(characterRoot, cameraTargetName) ?? characterRoot;
        Vector3 targetPosition = target.position;
        gameplayCamera.transform.position =
            targetPosition + target.rotation * cameraOffset;
        gameplayCamera.transform.rotation = Quaternion.LookRotation(
            targetPosition + lookOffset - gameplayCamera.transform.position);
    }

    private static Transform FindChild(Transform parent, string childName)
    {
        if (string.IsNullOrWhiteSpace(childName))
        {
            return null;
        }

        foreach (Transform child in parent.GetComponentsInChildren<Transform>(true))
        {
            if (string.Equals(child.name, childName, StringComparison.Ordinal))
            {
                return child;
            }
        }

        return null;
    }
}
